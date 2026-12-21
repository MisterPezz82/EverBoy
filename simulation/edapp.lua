-- Compare each 68000 write to the original GB file and allow only the RTC_GET request for timer games.
local function loadfilebytes(name)
    local f=assert(io.open(name,'rb'))
    local s=f:read('*a'); f:close(); return s
end
local rom=loadfilebytes(os.getenv("ORIGINAL"))
local color=os.getenv("COLOR")=="1"
local page=0
local function source(a,data,mask)
    local mb=(a&0x100000)~=0 and page+1 or ((a&0x80000)~=0 and page or 0)
    local pos=mb*0x100000+(a&0xfffff)-16384
    local h,l=rom:byte(pos+1,pos+2)
    if not l then return data end
    return h*256+l
end
local t,regs={},{}
local test=os.getenv('CLOCK_CASE')
local ack,seen=0,{}
local rx=os.getenv('MCU_TIME') or ''
local record=os.getenv('SAVE_RECORD') or ''
local want=os.getenv('CLOCK_EXPECT') or ''
local tx=''
local function byteof(s,index) return tonumber(s:sub(index*2+1,index*2+2),16) end
local frame,offset,reads,releases,started=0,0,0,0,false
local locked,cleared=false,false
local function tap(a,data,mask)
    if a==0x3e001c then return 0xb400+page end
    if a==0x3e0022 then
        assert(test and test~='bypass')
        if #tx==0 then return 0x800 end
        assert(tx=='2bd414eb',tx)
        return 0x800+#rx//2
    elseif a==0x3e0020 then
        assert(test and #rx>=2)
        local v=byteof(rx,0);rx=rx:sub(3);return v
    elseif a==0x3e001e then return ack end
    if a==0x3e0000 then return 0x4742 end
    if a==0x3e0002 then return 1 end
    if a==0x3e0016 then return color and 0x4335 or 0x5345 end
    if a==0x3e0018 then return 0x6059 end
    if a==0x3e000e then return started and (locked and 7 or 5) or 0 end
    if a==0x3e0010 then return frame end
    if a==0x3e0024 or a==0x3e0014 then return 0 end
    if a==0x3e0026 then return (offset//2)%65536 end
    if a==0x3e0028 then return (offset//2)//65536 end
    return regs[a] or 0
end
local function write(a,data,mask)
    if a==0x3e0014 then
        assert(not started and data>=0xb400 and data<=0xb403)
        page=data&3
        if page==0 then assert(offset==#rom)
        else assert(offset==(page+1)*1048576-16384) end
    end
    if a==0x3e0020 then
        assert(test and test~='bypass' and #tx<8);tx=tx..string.format('%02x',data);return
    end
    assert(a~=0x3e0022)
    if a==0x3e001e then
        assert(test)
        if data==0x5400 then ack=0x544d
        elseif data==0x54a5 then ack=0x5254
        else
            local n=(data>>8)-0x60
            assert(n>=0 and n<=12 and data%256==byteof(want,n),string.format('RTC byte %d got %02x expected %02x',n,data%256,byteof(want,n)))
            seen[n]=true
        end
    end
    regs[a]=data
    if a==0x3e0024 then assert(not cleared and data==1);cleared=true end
    if a==0x3e0026 then
        assert(cleared)
        local h,l=rom:byte(offset+1,offset+2)
        assert(h and h*256+l==data,"ROM word differs at "..offset)
        offset=offset+2
    end
    if a==0x3e0004 and data%2==1 and not started then
        assert(offset==#rom)
        local kind=rom:byte(0x148)
        local mapper=(kind==0 or kind==8 or kind==9) and 0 or kind<=3 and 1 or kind<=6 and 2 or kind<=19 and 3 or 5
        assert(regs[0x3e0008]==mapper and regs[0x3e000a]==#rom//16384-1 and regs[0x3e000c]==rom:byte(0x14a))
        local bat=kind==6 or ((kind==3 or kind==9 or kind==16 or kind==19 or kind==27 or kind==30) and rom:byte(0x14a)>0)
        assert(regs[0x3e001a]==(bat and 0x5341 or 0),"Unexpected battery mode")
        if test then
            assert(ack==0x5254 and tx==(test=='bypass' and '' or '2bd414eb'))
            for i=0,12 do assert(seen[i]) end
            print('PASS CLOCK '..test)
        end
        started=true
    end
end
emu.register_frame_done(function()
    frame=frame+1
    if frame==1 then
        local space=manager.machine.devices[':maincpu'].spaces['program']
        t[1]=space:install_read_tap(0x3e0000,0x3e0029,'registers',tap)
        t[2]=space:install_write_tap(0x3e0000,0x3e0029,'writes',write)
        t[3]=space:install_read_tap(0x080000,0x1fffff,'source',source)
        t[4]=space:install_read_tap(0xa10002,0xa10003,'pad',function()return 0xffff end)
        if test then
            t[5]=space:install_read_tap(0x200000,0x20003f,'journal',function(a,data,mask)
                return 0xff00+byteof(record,(a-0x200000)//2)
            end)
        end
    end
    if started then
        assert(page==0 and offset==#rom)
        print('PASS EDAPP '..offset..' bytes at frame '..frame)
        manager.machine:exit()
    elseif frame==1650 then
        print('TIMEOUT offset '..offset..' page '..page..' ack '..ack)
        manager.machine:exit()
    end
end)
