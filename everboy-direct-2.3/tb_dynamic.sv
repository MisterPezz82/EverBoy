module tb;
reg clk=0; always #10 clk=~clk;
reg reset=1,ce=0,pv=0;reg [1:0] mode=2;reg [14:0] pixel=0;
reg [12:0] addr=0;wire [15:0] data,seq,ls,bad;wire ready,leased;
reg take=0,drop=0,uniform_mode=0;
gb_framebuffer fb(clk,reset,ce,1'b1,mode,pv,pixel,take,drop,addr,data,ready,leased,seq,ls,bad,uniform_mode);
reg [14:0] raw [0:23039];integer i,j,file,f,frames,r;
reg [15:0] val;
task step;begin @(negedge clk);end endtask
task draw(input integer frame_id);begin
 for(i=0;i<23040;i=i+1)begin
   mode=3;pv=1;ce=1;pixel=raw[i];step();
   ce=0;repeat(12)step();
 end
 pv=0;ce=1;mode=1;repeat(15000)step();
end endtask
initial begin
 f=$fopen("frames.txt","r");file=$fopen("out.hex","w");
 r=$fscanf(f,"%d",frames);
 repeat(8)step();reset=0;ce=1;step();
 for(j=0;j<frames;j=j+1)begin
 for(i=0;i<23040;i=i+1)begin
   r=$fscanf(f,"%x",raw[i]); if(r!=1)$fatal(1,"short file");
 end
 uniform_mode=(j==frames-1);
 draw(j);
 if(j>0)begin
   if(!ready || !leased || ls!=seq || seq!=j)$fatal(1,"lease");
   // Release during the next picture, check delayed publish and skip that raster.
   mode=3;pv=1;repeat(5)step();drop=1;step();drop=0;repeat(10)step();
   pv=0;mode=1;repeat(5)step();
 end
 if(!ready || bad!=0 || seq!=j+1)$fatal(1,"frame %d bad=%d seq=%d state=%d",j,bad,seq,fb.state);
 take=1;step();take=0;
 for(i=0;i<6208;i=i+1)if(i<6120 || i>=6144)begin
   addr=i[12:0];repeat(3)step();
   $fdisplay(file,"%04x",data);
 end
 end
 $display("Passed %0d frame leases",frames);
 $fclose(file);$finish;
end
endmodule
