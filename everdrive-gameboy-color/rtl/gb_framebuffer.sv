// SPDX-License-Identifier: GPL-3.0-or-later
// Two 4bpp tile buffers. Hold the displayed bank until the DMA lease ends.
module gb_framebuffer(
    input clk, input reset, input ce, input lcd_on,
    input [1:0] mode, input pixel_valid, input [14:0] pixel,
    input acquire, input release_frame,
    input [12:0] host_word, output reg [15:0] host_data,
    output reg ready=0, output reg leased=0,
    output reg [15:0] sequence_number=0,
    output reg [15:0] leased_sequence=0,
    output reg [15:0] incomplete_frames=0, input uniform_color
);
// Two leased VDP pages, two 8-line strips. RGB digits stored as RRR GGG BBB.
    (* ramstyle="M9K" *) reg [15:0] pic0[0:6143],pic1[0:6143];
    reg [15:0] rd0,rd1;
    // Compare each page against its own prior contents. A lost lease, a
    // reset or a truncated page forces a complete refresh of both pages.
    reg [1:0] chain=0;
    reg delta_ok=0,attr_q=0;
    wire missed=ready && !release_frame;
    wire [12:0] compare_addr;
    wire [15:0] previous_word=page?rd1:rd0;
    wire [15:0] display_word=page?rd0:rd1;
    (* ramstyle="M9K" *) reg [8:0] strip[0:2559];
    (* ramstyle="M9K" *) reg [8:0] colors[0:127];
    reg page=0,pending=0,skip=0,closing=0,done=0;
    // Bit 12 identifies a same-frame alias. Aliases remain safe even on a
    // full refresh. Never expose the internal marker to the name table.
    wire [15:0] packed_read=attr_q ? {display_word[12] || (display_word[15] && delta_ok),
        display_word[14:13],4'd0,display_word[8:0]} : display_word;
    reg [8:0] color_q;
    reg pal_q;
    wire [13:0] base=page?14'd6144:14'd0;
    wire locked=(leased && !release_frame) || (acquire && ready);
    wire publish=pending && !locked;
    always @(posedge clk) begin
        rd0<=pic0[page?host_word:compare_addr];
        rd1<=pic1[page?compare_addr:host_word];
        attr_q<=host_word>=5760 && host_word<6120;
        color_q<=colors[{~page,host_word[5:0]}];
        pal_q<=host_word[12:11]==3;
        host_data<=!ready?16'h5555:pal_q?
          {4'd0,color_q[2:0],1'b0,color_q[5:3],1'b0,color_q[8:6],1'b0}:packed_read;
    end
    function automatic [2:0] quant(input [4:0] v);
        quant=v<3?0:v<7?1:v<12?2:v<16?3:v<20?4:v<25?5:v<29?6:7;
    endfunction
    wire [8:0] rounded={quant(pixel[4:0]),quant(pixel[9:5]),quant(pixel[14:10])};
    reg [1:0] last_mode=0;
    reg was_on=0,single_bank=0;
    reg [7:0] x=0,y=0;
    reg [14:0] count=0;
    wire blank=ce && lcd_on && was_on && mode==1 && last_mode!=1;
    wire incoming=ce && lcd_on && was_on && pixel_valid && count<23040 && mode!=1;
    wire blocked=(pending && !publish) || closing;
    wire accept=incoming && !blocked && !skip;
    wire line_set=accept && x==159 && y[2:0]==7;
    wire [11:0] wr_strip=(y[3]?12'd1280:12'd0)+{1'b0,x[7:3],y[2:0],x[2:0]};
    reg [8:0] source;
    reg [4:0] col=0;
    reg [8:0] tile=0;
    reg half=0;
    reg [5:0] pos=0;
    wire [11:0] rd_strip=(half?12'd1280:12'd0)+{1'b0,col,pos};
    // Tentative bank per tile. Committed entries are immutable until the next frame.
    // Only bank 0 reserves colours for the bezel.
    reg [134:0] p0,p1,p2,p3,trial;
    reg [3:0] n0,n1,n2,n3,used;
    reg [2:0] attempt;
    // Evaluate every palette against this tile, then replay just the winner.
    reg [1:0] winner;
    reg [11:0] error_sum;
    reg [20:0] best;
    wire [1:0] bank=attempt==0?1:attempt==1?3:attempt==2?2:attempt==3?0:winner;
    wire [134:0] selected=bank==0?p0:bank==1?p1:bank==2?p2:p3;
    wire [3:0] size=bank==0?n0:bank==1?n1:bank==2?n2:n3;
    localparam IDLE=0,LOAD=1,READ=2,MATCH=3,DRAIN=4,ATTR=5,PAL=6,LOOKUP=7,VERIFY=8,RESOLVE=9,STORE=10;
    reg [3:0] state=IDLE;
    reg [3:0] drain;
    reg [5:0] pa;
    wire [14:0] hits;
    wire [3:0] exact;
    function automatic [2:0] diff(input [2:0] a,input [2:0] b);
        diff=a>b?a-b:b-a;
    endfunction
    // Score overfull tiles by actual colour error. Distance and
    // reduction are pipelined so the two-clock pixel cadence never changes.
    reg [9:0] d0[0:15],d1[0:7],d2[0:3],d3[0:1],d4;
    genvar i;
    generate for(i=0;i<15;i=i+1) begin: lut
        wire [8:0] c=trial[i*9+:9];
        assign hits[i]=(used>i && source==c);
        wire [2:0] r=diff(source[8:6],c[8:6]);
        wire [2:0] g=diff(source[5:3],c[5:3]);
        wire [2:0] b=diff(source[2:0],c[2:0]);
        wire [5:0] distance={2'd0,r,1'b0}+{2'd0,g,1'b0}+{3'd0,g}+{3'd0,b};
        localparam [3:0] slot=i+1;
        always @(posedge clk) d0[i]<={distance,slot};
    end
    for(i=0;i<8;i=i+1) begin:level1
        always @(posedge clk) d1[i]<=d0[2*i]<d0[2*i+1]?d0[2*i]:d0[2*i+1];
    end
    for(i=0;i<4;i=i+1) begin:level2
        always @(posedge clk) d2[i]<=d1[2*i]<d1[2*i+1]?d1[2*i]:d1[2*i+1];
    end
    for(i=0;i<2;i=i+1) begin:level3
        always @(posedge clk) d3[i]<=d2[2*i]<d2[2*i+1]?d2[2*i]:d2[2*i+1];
    end endgenerate
    assign exact={|(hits & 15'h7f80),|(hits & 15'h7878),|(hits & 15'h6666),|(hits & 15'h5555)};
    wire [3:0] additions=used-size;
    // Error dominates. Before learning, prefer banks with six or fewer
    // colours. With aliases, charge two extra slots above eleven.
    // This preserves room for mixed sprite/background tiles later in
    // the raster without another pass or any change to the DMA cadence.
    wire crowded=(used>=(reduced && !single_bank ? 12 : 7)) && (used!=size);
    wire [4:0] cost={1'b0,additions}+{3'd0,crowded && reduced && !single_bank,crowded && (!reduced || single_bank)};
    wire [20:0] score={error_sum,cost,size};
    wire commit=single_bank || attempt==4;
    reg [3:0] code[0:4];
    reg [5:0] offset[0:4];
    reg [4:0] valid=0;
    reg [11:0] shift;
    wire [3:0] shade=code[4]==0?d4[3:0]:code[4];
    // Scene-wide RGB333 aliases. Statistics run on the source, before
    // reduction. The LCD supplies separated pixel strobes. The one-cycle
    // pipeline also keeps the new RAM off the tile matcher critical path.
    (* ramstyle="M9K" *) reg [11:0] frequency[0:511];
    (* ramstyle="M9K" *) reg [9:0] aliases[0:511];
    localparam TRACK=0, BUILD=1, CLEAR=2;
    reg [1:0] phase=CLEAR;
    reg [8:0] cursor=0;
    reg [3:0] substep=0;
    reg [8:0] neighbour;
    reg [8:0] input_q, near_q, origin, preferred, popularity;
    reg [9:0] alias_q;
    reg [11:0] strip_q;
    reg accept_q=0,stat_q=0,reduce_q=0;
    reg [6:0] distinct=0;
    reg [13:0] unfamiliar=0;
    reg reduced=0,overflowed=0,dirty_stats=1;
    reg [1:0] priority_q, choice;
    // Query nearest blues, then reds, then greens. Invalid neighbours
    // read the centre itself and thus cannot win a strict comparison.
    always @* begin
        neighbour=cursor;
        case(substep)
          1:if(cursor[2:0]!=0) neighbour=cursor-9'd1;
          2:if(cursor[2:0]!=7) neighbour=cursor+9'd1;
          3:if(cursor[8:6]!=0) neighbour=cursor-9'd64;
          4:if(cursor[8:6]!=7) neighbour=cursor+9'd64;
          5:if(cursor[5:3]!=0) neighbour=cursor-9'd8;
          6:if(cursor[5:3]!=7) neighbour=cursor+9'd8;
          default:;
        endcase
    end
    // Each RGB333 pair at distance one has a unique lower endpoint.
    // Count undirected boundaries, not just how often either shade occurs.
    // Three saturating 5-bit counters per lower endpoint (blue, red, green).
    (* ramstyle="M9K" *) reg [14:0] contacts[0:511];
    (* ramstyle="M9K" *) reg [8:0] upper_line[0:159];
    reg [8:0] above,left,prior,top_pixel;
    reg [7:0] captured_x;
    reg has_left,has_above;
    reg [5:0] sample_pipe=0;
    reg [8:0] here,other;
    reg compare_pair=0;
    wire [8:0] lower=here<other ? here : other;
    wire [8:0] higher=here<other ? other : here;
    reg [8:0] pair_addr,hist_addr;
    reg [2:0] pair_channel,inc_channel;
    reg [14:0] contacts_q;
    wire [8:0] test_addr=neighbour<cursor ? neighbour : cursor;
    wire [8:0] contact_addr=phase==BUILD ? test_addr : pair_addr;
    wire protected_edge=priority_q==1 ? &contacts_q[4:0] :
                        priority_q==2 ? &contacts_q[9:5] : &contacts_q[14:10];
    wire [14:0] incremented={
      inc_channel[2] && !(&contacts_q[14:10]) ? contacts_q[14:10]+5'd1 : contacts_q[14:10],
      inc_channel[1] && !(&contacts_q[9:5]) ? contacts_q[9:5]+5'd1 : contacts_q[9:5],
      inc_channel[0] && !(&contacts_q[4:0]) ? contacts_q[4:0]+5'd1 : contacts_q[4:0]};
    always @(posedge clk)begin
        // Read the previous scanline one cycle before overwriting its pixel.
        above<=upper_line[x];
        if(accept)begin
            left<=prior; prior<=rounded;
            has_left<=x!=0; has_above<=y!=0;
            here<=rounded; captured_x<=x;
        end
        if(accept_q)upper_line[captured_x]<=here;
        sample_pipe<={sample_pipe[4:0],accept && phase==TRACK};
        if(sample_pipe[0])begin
            other<=left; top_pixel<=above;
        end
        if(sample_pipe[3])other<=top_pixel;
        compare_pair<=(sample_pipe[0] && has_left) || (sample_pipe[3] && has_above);
        pair_addr<=lower;
        pair_channel[0]<=compare_pair && lower[2:0]!=7 && higher==lower+9'd1;
        pair_channel[1]<=compare_pair && lower[8:6]!=7 && higher==lower+9'd64;
        pair_channel[2]<=compare_pair && lower[5:3]!=7 && higher==lower+9'd8;
        inc_channel<=pair_channel;
        hist_addr<=pair_addr;
        contacts_q<=contacts[contact_addr];
        if(phase==CLEAR)contacts[cursor]<=0;
        else if(phase==TRACK && |inc_channel)contacts[hist_addr]<=incremented;
        if(reset || (ce && !lcd_on))begin
            sample_pipe<=0;compare_pair<=0;pair_channel<=0;inc_channel<=0;
        end
    end
    // Ignore isolated palette misses smaller than one 8x8 tile in total.
    reg [6:0] missed_pixels=0;
    always @(posedge clk)begin
        if(reset || (accept && count==0))missed_pixels<=0;
        else if(commit && valid[4] && code[4]==0 && !missed_pixels[6])
            missed_pixels<=missed_pixels+1'b1;
    end

    // Keep space for large flat regions even when first encountered late
    // in the raster. Each shade crosses 10% coverage at most once. The
    // lower-frequency scene learner still sees its original 9-bit cap.
    reg [11:0] area_q;
    wire [8:0] freq_q=(|area_q[11:9]) ? 9'd511 : area_q[8:0];
    reg [53:0] anchors,collecting;
    reg [2:0] anchor_count=0, collected=0;
    reg prior_eligible=0;
    // Require two complete pictures with the same major shades and
    // threshold-crossing order. Never seed from a one-frame flash.
    wire area_match=(anchors==collecting);
    wire area_eligible=!dirty_stats && !single_bank && !reduced &&
                       !missed_pixels[6] && collected>=4 && collected<=6;
    reg area_hit=0;
    reg [8:0] area_colour;
    always @(posedge clk) begin
        area_hit<=stat_q && area_q==12'd2303;
        area_colour<=input_q;
        if(accept && count==0)begin collected<=0;collecting<=0;end
        else if(area_hit && collected!=7)begin
            collecting<={collecting[44:0],area_colour};
            collected<=collected+1'b1;
        end
        // Bank 1 stays majority free. Avoid seeding with a few isolated
        // colours or competing with a learned remap. Latch on completion.
        if(done && closing)begin
            anchors<=collecting;
            prior_eligible<=area_eligible;
            anchor_count<=(area_eligible && prior_eligible && area_match) ? collected : 0;
        end
        if(reset || (ce && !lcd_on) || (blank && !skip && count!=23040))begin
            anchor_count<=0;collected<=0;area_hit<=0;prior_eligible<=0;
        end
    end
    wire [8:0] freq_addr=phase==BUILD ? neighbour : rounded;
    // Do not borrow a nearby shade from a scene that never used this colour.
    wire [8:0] mapped=reduce_q && alias_q[9] ? alias_q[8:0] : input_q;
    always @(posedge clk) begin
        input_q<=rounded; strip_q<=wr_strip;accept_q<=accept && !reset;
        reduce_q<=reduced && !(count==0 ? uniform_color : single_bank);
        stat_q<=accept && phase==TRACK;
        area_q<=frequency[freq_addr];
        alias_q<=aliases[rounded];
        if(phase==CLEAR) frequency[cursor]<=0;
        else if(stat_q && area_q<2304) frequency[input_q]<=area_q+1'b1;
        if(phase==BUILD && substep==8)
            aliases[cursor]<={origin!=0,preferred};
        if(accept_q)strip[strip_q]<=mapped;
        source<=strip[rd_strip];
    end
    always @(posedge clk) begin
        near_q<=neighbour;
        priority_q<=substep[2:1]+{1'b0,substep[0]};
        if(stat_q)begin
            if(freq_q==0 && distinct<127)distinct<=distinct+1'b1;
            if(!alias_q[9] && unfamiliar<8192)unfamiliar<=unfamiliar+1'b1;
        end
        if(accept && count==0)overflowed<=0;
        if(commit && valid[4] && code[4]==0)overflowed<=1;
        case(phase)
          CLEAR:begin
            distinct<=0;unfamiliar<=0;
            if(cursor==0)dirty_stats<=accept;
            if(cursor==511)phase<=TRACK;
            cursor<=cursor+1'b1;
          end
          BUILD:begin
            if(substep==1)begin
                origin<=freq_q;preferred<=cursor;choice<=0;popularity<=0;
            end
            if(substep>=2 && substep<=7 && cursor!=0 && cursor!=511 &&
                !protected_edge && freq_q>origin && (choice==0 || (choice==priority_q && freq_q>popularity)))begin
                preferred<=near_q;popularity<=freq_q;choice<=priority_q;
            end
            substep<=substep+1'b1;
            if(substep==8)begin
                cursor<=cursor+1'b1;substep<=0;
                if(cursor==511)begin reduced<=1;phase<=CLEAR;end
            end
          end
          default:begin
            if(done && closing)begin
                cursor<=0;substep<=0;phase<=CLEAR;
                if(dirty_stats || single_bank || distinct<5 || unfamiliar>=8192)reduced<=0;
                if(!reduced && !dirty_stats && !single_bank && overflowed && missed_pixels[6] &&
                   distinct>=16 && distinct<=64) phase<=BUILD;
            end
            if(blank && !skip && count!=23040)begin phase<=CLEAR;cursor<=0;reduced<=0;end
          end
        endcase
        // A shortened VBlank can skip learning, never switch mid-picture.
        if(accept && phase!=TRACK)begin
            dirty_stats<=1;
            if(phase==BUILD)begin phase<=CLEAR;cursor<=0;reduced<=0;end
        end
        if(reset || (ce && !lcd_on))begin
            reduced<=0;overflowed<=0;phase<=CLEAR;cursor<=0;dirty_stats<=1;
        end
    end

    integer k,j;
    always @(posedge clk) begin
        d0[15]<=10'h3ff;
        d4<=d3[0]<d3[1]?d3[0]:d3[1];
        code[0]<=|hits?exact:used+4'd1;
        offset[0]<=pos;
        for(k=1;k<5;k=k+1) begin code[k]<=code[k-1]; offset[k]<=offset[k-1]; end
        valid<={valid[3:0],state==MATCH};
        if(valid[4]) shift<={shift[7:0],shade};
        if(reset || (ce && !lcd_on)) valid<=0;
    end
    // The pipeline supplies the next packed word address one tick early.
    // The index only selects a candidate. Compare every packed word
    // against the already rendered prefix of this page before aliasing.
    // A stale entry is safe because only lower tile numbers can qualify.
    (* ramstyle="M9K" *) reg [8:0] dictionary[0:511];
    reg [8:0] hash,candidate,resolved;
    reg [4:0] probe;
    reg equal_tile;
    reg [255:0] words;
    wire [12:0] attr_addr=13'd5760+{4'd0,tile};
    assign compare_addr=state==LOAD ? attr_addr :
        state==VERIFY ? (probe==16 ? 13'd5760+{4'd0,candidate} : {candidate,probe[3:0]}) :
        {tile,offset[3][5:2]};
    reg changed;
    wire [15:0] new_word={shift,shade};
    wire write_pixel=commit && valid[4] && offset[4][1:0]==3;
    wire write_attr=state==STORE;
    wire [12:0] dst=write_attr?(13'd5760+{4'd0,tile}):{tile,offset[4][5:2]};
    wire [15:0] payload=write_attr?{!changed,bank,equal_tile,3'd0,equal_tile?resolved:tile}:new_word;
    always @(posedge clk) begin
        // A previous alias did not write its own VRAM slot. Restore
        // that slot if it becomes a real tile, even if its pixels match.
        if(state==READ && pos==0) changed<=previous_word[12];
        if(state==LOAD) hash<=0;
        if(write_pixel) begin
            hash<={hash[5:0],hash[8:6]} ^ new_word[8:0] ^ {new_word[15:9],2'b0};
            words<={new_word,words[255:16]};
        end
        if(state==ATTR && commit) candidate<=dictionary[hash];
        if(state==LOOKUP) begin
            probe<=0;
            equal_tile<=candidate<tile;
        end
        if(state==VERIFY) begin
            probe<=probe+1'b1;
            if(probe!=0) begin
                if(previous_word!=words[15:0]) equal_tile<=0;
                words<={16'd0,words[255:16]};
            end
        end
        // Resolve through the candidate's descriptor, never an alias chain.
        if(state==RESOLVE) resolved<=previous_word[8:0];
        if(write_attr) dictionary[hash]<=tile;
        if(write_pixel && previous_word!=new_word) changed<=1;
        if(write_pixel || write_attr)begin
            if(page)pic1[dst]<=payload;else pic0[dst]<=payload;
        end
        if(state==PAL) colors[{page,pa}]<=pa[3:0]==0?9'd0:trial[8:0];
    end
    always @(posedge clk) begin
        if(reset) begin
            chain<=0;delta_ok<=0;count<=0; x<=0;y<=0;page<=0; ready<=0; leased<=0;
            last_mode<=0; was_on<=0;pending<=0;skip<=0;closing<=0;done<=0;
            sequence_number<=0;leased_sequence<=0;incomplete_frames<=0;
            state<=IDLE;tile<=0;
        end else begin
            if(release_frame && leased)begin ready<=0;leased<=0;end
            if(acquire && ready)begin leased<=1;leased_sequence<=sequence_number;end
            if(publish)begin
                delta_ok<=!missed && chain==2;
                chain<=missed?1:chain==2?2:chain+1'b1;
            end
            if((ce && !lcd_on) || (blank && !skip && count!=23040) || (line_set && state!=IDLE))
                chain<=0;
            if(publish)begin
                page<=~page;ready<=1;pending<=0;sequence_number<=sequence_number+1'b1;
            end
            if(ce) begin last_mode<=mode;was_on<=lcd_on;end
            if(incoming && blocked)skip<=1;
            if(accept) begin
                if(count==0) begin
                    p0<={63'd0,9'o777,9'o262,9'o772,9'o701,9'o567,9'o157,9'o112,9'o000};
                    p2<=0;p1<={81'd0,anchors};p3<=0;
                    n0<=8;n1<=uniform_color ? 0 : {1'b0,anchor_count};n2<=0;n3<=0;
                    tile<=0;done<=0;single_bank<=uniform_color;
                end
                count<=count+1'b1;
                if(x==159)begin x<=0;y<=y+1'b1;end else x<=x+1'b1;
            end
            if(blank) begin
                count<=0;x<=0;y<=0;skip<=0;
                if(!skip && count==23040)closing<=1;
                else if(!skip)begin incomplete_frames<=incomplete_frames+1'b1;state<=IDLE;end
            end
            if(closing && done) begin closing<=0;done<=0;pending<=1;end
            if(valid[4] && code[4]==0) error_sum<=error_sum+{6'd0,d4[9:4]};
            case(state)
              IDLE: if(line_set) begin half<=y[3];col<=0;attempt<=0;state<=LOAD;end
              LOAD: begin error_sum<=0;trial<=selected;used<=size;pos<=0;state<=READ;end
              READ: state<=MATCH;
              MATCH: begin
                  if(!(|hits) && used<15)begin
                      for(j=0;j<15;j=j+1)if(used==j)trial[j*9+:9]<=source;
                      used<=used+1'b1;
                  end
                  if(pos==63)begin state<=DRAIN;drain<=5;end
                  else begin pos<=pos+1'b1;state<=READ;end
              end
              DRAIN: if(drain==1)state<=ATTR;else drain<=drain-1'b1;
              ATTR: if(!commit)begin
                  if(attempt==0 || score<best)begin best<=score;winner<=bank;end
                  attempt<=attempt+1'b1;state<=LOAD;
              end else begin
                  state<=LOOKUP;
              end
              LOOKUP: state<=VERIFY;
              VERIFY: if(probe==16) state<=RESOLVE;
              RESOLVE: state<=STORE;
              STORE: begin
                  case(bank)
                    0:begin p0<=trial;n0<=used;end
                    1:begin p1<=trial;n1<=used;end
                    2:begin p2<=trial;n2<=used;end
                    3:begin p3<=trial;n3<=used;end
                  endcase
                  tile<=tile+1'b1;
                  if(tile==359)begin pa<=0;state<=PAL;end
                  else if(col==19)state<=IDLE;
                  else begin col<=col+1'b1;attempt<=0;state<=LOAD;end
              end
              PAL: begin
                  if(pa[3:0]==0)case(pa[5:4])
                    0:trial<=p0;
                    1:trial<=p1;
                    2:trial<=p2;
                    3:trial<=p3;
                  endcase
                  else trial<={9'd0,trial[134:9]};
                  if(pa==63)begin done<=1;state<=IDLE;end
                  pa<=pa+1'b1;
              end
              default:state<=IDLE;
            endcase
            // Incomplete input or an unexpected strip overrun cannot publish a partial page.
            if((blank && !skip && count!=23040) || (line_set && state!=IDLE)) begin
                state<=IDLE;
                if(line_set && state!=IDLE)skip<=1;
            end
            if(ce && !lcd_on)begin
                state<=IDLE;count<=0;x<=0;y<=0;skip<=0;closing<=0;done<=0;
            end
        end
    end
endmodule

