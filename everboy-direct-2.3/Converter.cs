// SPDX-License-Identifier: GPL-3.0-or-later
using System;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Reflection;
using System.Security.Cryptography;
using System.Diagnostics;

internal sealed class Converter {
    const int Bank=16384, Capacity=2097152;
    readonly string root;
    public static string Family(int mode) { return mode==1?"Game Boy Color":"Game Boy"; }
    public static string Output(string parent,int mode) { return Path.Combine(parent,Family(mode)); }
    readonly Action<string> notify;
    readonly bool[] installed=new bool[2];
    readonly HashSet<string> seen=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
    readonly byte[][] hosts={Resource("gb.host"),Resource("gbc.host")};
    readonly byte[][] clocks={Resource("gb.rtc"),Resource("gbc.rtc")};
    readonly byte[][] maps={Resource("gb.rbf"),Resource("gbc.rbf")};
    public volatile bool Cancel;
    public int SaveGames, Made, Same, Failed, Packed, Timers;
    public readonly List<string> Log=new List<string>();
    public bool Success { get { return !Cancel && Made+Same>0; } }
    public string Summary="";
    public Converter(string target,Action<string> progress) {
        root=Path.GetFullPath(target);
        notify=progress;
    }
    static byte[] Resource(string name) {
        using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
        using(var b=new MemoryStream()){s.CopyTo(b);return b.ToArray();}
    }
    static void Check(bool ok,string reason) {if(!ok)throw new InvalidDataException(reason);}
    static void Put(byte[] b,int p,int val) {b[p]=(byte)(val>>8);b[p+1]=(byte)val;}
    static void Long(byte[] b,int p,int val) {Put(b,p,val>>16);Put(b,p+2,val);}
    static int Sum(byte[] b,int start) {
        int val=0;
        for(int i=start;i<b.Length;i+=2)val+=(b[i]<<8)+b[i+1];
        return val&65535;
    }
    // Fast single-candidate LZ search within one 16 KiB Game Boy bank.
    static int Pack(byte[] a,int start,byte[] outbuf,int[] table) {
        Array.Clear(table,0,table.Length);
        int z=0,lit=start,i=start,end=start+Bank;
        while(i<end) {
            int best=0,d=0;
            if(i+3<end) {
                int h=unchecked((int)((BitConverter.ToUInt32(a,i)*2654435761u)>>18));
                int p=table[h]-1;
                table[h]=i+1;
                if(p>=start) {
                    int max=Math.Min(130,end-i);
                    while(best<max && a[p+best]==a[i+best])best++;
                    d=i-p;
                }
            }
            if(best>=4 || i-lit==128) {
                if(lit<i) {
                    outbuf[z++]=(byte)(i-lit-1);
                    Buffer.BlockCopy(a,lit,outbuf,z,i-lit);z+=i-lit;lit=i;
                }
                if(best>=4) {
                    outbuf[z++]=(byte)(128+best-3);
                    Put(outbuf,z,d);z+=2;i+=best;lit=i;
                }
                if(z>=Bank)return Bank;
            }
            if(best<4)i++;
        }
        if(lit<i){outbuf[z++]=(byte)(i-lit-1);Buffer.BlockCopy(a,lit,outbuf,z,i-lit);z+=i-lit;}
        return Math.Min(z,Bank);
    }
    static int Validate(byte[] b) {
        Check(b.Length>=32768 && b.Length<=8388608 && b[0x148]<=8 && (32768<<b[0x148])==b.Length,"ROM length differs from its header");
        int sum=0;
        for(int i=0x134;i<0x14d;i++)sum-=1+b[i];
        Check((sum&255)==b[0x14d],"Invalid Game Boy header checksum");
        int kind=b[0x147],mode=(b[0x143]==128 || b[0x143]==192)?1:0;
        Check(b[0x149]<=5,"Unsupported RAM size");
        int max=0;
        switch(kind) {
            case 0: case 8: case 9:max=32768;break;
            case 1: case 2: case 3:case 15: case 16: case 17: case 18: case 19:max=2097152;break;
            case 5: case 6:max=262144;break;
            case 28: case 29: case 30:
                Check(mode==1 && b[0x149]!=4,"Unsupported rumble layout");
                max=4194304;break;
            case 25: case 26: case 27:max=mode==1?4194304:8388608;break;
            default:throw new InvalidDataException("Unsupported cartridge type 0x"+kind.ToString("X2"));
        }
        Check(b.Length<=max,"Above the mapper's ROM size limit");
        return mode;
    }
    static int SaveSize(byte[] b) {
        switch(b[0x147]) {
            case 6:return 512; // MBC2 has 512 internal nibbles.
            case 3:case 9:case 0x10:case 0x13:case 0x1b:case 0x1e:
                return new int[]{0,2048,8192,32768,131072,65536}[b[0x149]];
            default:return 0;
        }
    }
    // The 68000 pays to expand each compressed bank. All banks expand to
    // the same size, so taking the largest aligned savings first gives the
    // minimum number of compressed banks that fit the launch window.
    static byte[][] SelectBanks(byte[] b,int limit,out int packedCount) {
        int count=b.Length/Bank;
        int excess=Bank+2*count+b.Length-limit;
        packedCount=0;
        var chosen=new byte[count][];
        if(excess<=0)return chosen;
        var tmp=new byte[Bank+512];
        var table=new int[Bank];
        var candidates=new byte[count][];
        var savings=new int[count];
        for(int i=0;i<count;i++) {
            int n=Pack(b,i*Bank,tmp,table);
            savings[i]=Bank-((n+1)&~1);
            if(savings[i]<=0)continue;
            candidates[i]=new byte[n];
            Buffer.BlockCopy(tmp,0,candidates[i],0,n);
        }
        // OrderByDescending is stable. Ties use the earliest ROM bank.
        foreach(int i in Enumerable.Range(0,count).OrderByDescending(k=>savings[k])) {
            if(excess<=0 || savings[i]==0)break;
            chosen[i]=candidates[i];
            packedCount++;
            excess-=savings[i];
        }
        Check(excess<=0,"Still exceeds "+(limit>>20)+" MiB after compression");
        return chosen;
    }
    byte[] Make(byte[] b,int mode,string title,out int packedCount) {
        int limit=mode==1 && b.Length>Capacity?2*Capacity:Capacity;
        var selected=SelectBanks(b,limit,out packedCount);
        var md=new byte[Math.Min(limit,2*b.Length)];
        bool timer=b[0x147]==15 || b[0x147]==16;
        byte[] launcher=timer?clocks[mode]:hosts[mode];
        Buffer.BlockCopy(launcher,0,md,0,launcher.Length);
        int pos=Bank;
        for(int i=0;i<selected.Length;i++) {
            var compressed=selected[i];
            int n=compressed==null?Bank:compressed.Length;
            int aligned=(n+1)&~1;
            Check(pos+2+aligned<=md.Length,"Packed game exceeds launcher capacity");
            Put(md,pos,n);pos+=2;
            Buffer.BlockCopy(compressed??b,compressed==null?i*Bank:0,md,pos,n);
            pos+=aligned;
        }
        int length=(pos+65535)&~65535;
        if(md.Length!=length)Array.Resize(ref md,length);
        string label=("EVERBOY "+(mode==1?"GBC ":"GB ")+title.ToUpperInvariant()).PadRight(48).Substring(0,48);
        Encoding.ASCII.GetBytes(label+label).CopyTo(md,0x120);
        Encoding.ASCII.GetBytes(mode==1?"GM EBDC01 -00 ":"GM EBDG01 -00 ").CopyTo(md,0x180);
        int saveBytes=SaveSize(b);
        if(timer) {
            // Timer records use the upper byte lane alongside the existing GB save.
            Long(md,0x1b0,0x5241e020);Long(md,0x1b4,0x200000);
            Long(md,0x1b8,0x1fffff+2*(saveBytes==0?8192:saveBytes));
        } else if(saveBytes>0) {
            // One GB byte per odd address in the EverDrive Pro 16-bit backup bus.
            Long(md,0x1b0,0x5241f820);
            Long(md,0x1b4,0x200001);
            Long(md,0x1b8,0x200000+saveBytes*2-1);
        }
        Long(md,0x1a4,md.Length-1);
        Long(md,0x3f00,0x45424431);Long(md,0x3f04,b.Length);Long(md,0x3f08,pos);
        Put(md,0x3f0c,Sum(b,0));Put(md,0x18e,Sum(md,0x200));
        return md;
    }
    static bool Equal(string path,byte[] b) {
        if(new FileInfo(path).Length!=b.Length)return false;
        var c=File.ReadAllBytes(path);
        for(int i=0;i<b.Length;i++)if(c[i]!=b[i])return false;
        return true;
    }
    static void Save(string path,byte[] bytes) {
        var tmp=Path.Combine(Path.GetDirectoryName(path),Guid.NewGuid().ToString("N")+".tmp");
        try {File.WriteAllBytes(tmp,bytes);File.Move(tmp,path);}
        finally {if(File.Exists(tmp))File.Delete(tmp);}
    }
    void Record(string status,string path,string detail) {
        string line=status+"    "+path+"    "+detail;
        Log.Add(line);notify(line);
    }
    void Error(string source,Exception e) {Failed++;Record("Skipped",source,e.Message);}
    void ConvertFile(string source,string entry,Stream input,long len) {
        Check(len>=32768 && len<=8388608,"Outside 32 KiB to 8 MiB");
        var b=new byte[(int)len];
        for(int p=0;p<len;) {int got=input.Read(b,p,b.Length-p);Check(got>0,"Truncated data");p+=got;}
        Check(input.ReadByte()==-1,"Extra bytes at end");
        int mode=Validate(b);
        string name=Path.GetFileNameWithoutExtension(entry);
        foreach(char c in Path.GetInvalidFileNameChars())name=name.Replace(c,'_');
        name=name.Trim(' ','.');
        if(name.Length==0)name="Game";
        if(name.Length>96)name=name.Substring(0,96).TrimEnd();
        if(System.Text.RegularExpressions.Regex.IsMatch(name,@"^(CON|PRN|AUX|NUL|COM\d|LPT\d)(\.|$)",System.Text.RegularExpressions.RegexOptions.IgnoreCase))name="_"+name;
        int packedCount;
        byte[] md=Make(b,mode,name,out packedCount);
        string family=Family(mode);
        string folder=Output(root,mode);
        if(!installed[mode]) {
            Directory.CreateDirectory(folder);
            var fpga=Path.Combine(folder,"mapper.rbf");
            if(File.Exists(fpga)) Check(Equal(fpga,maps[mode]),"A different mapper.rbf exists in "+folder+". Select a new output folder.");
            else Save(fpga,maps[mode]);
            installed[mode]=true;
        }
        var path=Path.Combine(folder,name+".md");
        if(File.Exists(path) && !Equal(path,md)) {
            using(var sha=SHA256.Create())name+=" ["+BitConverter.ToString(sha.ComputeHash(md),0,5).Replace("-","")+"]";
            path=Path.Combine(folder,name+".md");
        }
        bool same=File.Exists(path);
        if(same) {Check(Equal(path,md),"Output conflict, file preserved");Same++;}
        else {Save(path,md);Made++;if(packedCount>0)Packed++;}
        bool rtc=b[0x147]==15 || b[0x147]==16;
        if(rtc)Timers++;
        int backup=SaveSize(b);
        if(backup!=0)SaveGames++;
        Record(same?"Existing":"Created",family+@"\"+name+".md", (backup==0?"":"SRAM "+backup+" B  ")+(rtc?"MBC3 RTC  ":"")+(packedCount>0?"Packed "+packedCount+"/"+(b.Length/Bank)+" banks  ":"")+source);
    }
    static bool Game(string p) {
        var ext=Path.GetExtension(p).ToLowerInvariant();return ext==".gb" || ext==".gbc";
    }
    void Visit(string path,bool explicitInput) {
        if(Cancel)return;
        try {
            path=Path.GetFullPath(path);
            if(!seen.Add(path))return;
            if(Directory.Exists(path)) {
                if(!explicitInput && ((File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0 || String.Equals(path,root,StringComparison.OrdinalIgnoreCase)))return;
                foreach(var f in Directory.EnumerateFileSystemEntries(path)) {if(Cancel)return;Visit(f,false);}
            } else if(Game(path)) {
                using(var s=File.OpenRead(path))ConvertFile(path,path,s,s.Length);
            } else if(path.EndsWith(".zip",StringComparison.OrdinalIgnoreCase)) {
                using(var z=ZipFile.OpenRead(path)) {
                    bool found=false;
                    foreach(var e in z.Entries) {
                        if(Cancel)return;
                        if(!Game(e.Name))continue;
                        found=true;
                        var origin=path+" / "+e.FullName;
                        try {using(var s=e.Open())ConvertFile(origin,e.Name,s,e.Length);}
                        catch(Exception ex){Error(origin,ex);}
                    }
                    if(explicitInput && !found)throw new InvalidDataException("No GB or GBC files in ZIP");
                }
            } else if(explicitInput)throw new InvalidDataException("Choose GB, GBC, ZIP or a folder");
        } catch(Exception e){Error(path,e);}
    }
    public void Run(string[] inputs) {
        var timer=Stopwatch.StartNew();
        foreach(string p in inputs)Visit(p,true);
        Summary=(Cancel?"Stopped    ":Success?"Success    ":"No games converted    ")+Made+" created    "+Same+" existing    "+Failed+" skipped    "+timer.Elapsed.TotalSeconds.ToString("0.00")+" s";
        if(Made+Same+Failed==0 && !Cancel)Summary="No .gb or .gbc games found in the selected files and folders.";
        if(SaveGames>0)Summary+="    "+SaveGames+" SRAM";
        if(Timers>0)Summary+="    "+Timers+" RTC";
        Log.Insert(0,Summary);
    }
}
