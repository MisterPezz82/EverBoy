// SPDX-License-Identifier: GPL-3.0-or-later
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Reflection;
using System.Runtime.InteropServices;
using System.IO;
using System.Windows.Forms;

sealed class Effects : IDisposable {
    [DllImport("winmm.dll",EntryPoint="PlaySoundW")]
    static extern bool PlaySound(IntPtr sound,IntPtr module,uint flags);
    GCHandle active;
    public bool muted;
    readonly string file=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"EverBoy Direct","mute");
    public Effects(){muted=File.Exists(file);}
    public void Stop() {
        if(!active.IsAllocated)return;
        PlaySound(IntPtr.Zero,IntPtr.Zero,0);
        active.Free();
    }
    public void Toggle() {
        Stop();muted=!muted;
        try {
            if(muted){Directory.CreateDirectory(Path.GetDirectoryName(file));File.WriteAllText(file,"1");}
            else if(File.Exists(file))File.Delete(file);
        } catch(IOException){} catch(UnauthorizedAccessException){}
        if(!muted)Play("tick");
    }
    public void Play(string name) {
        if(muted)return;
        Stop();
        using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream(name+".wav")){
            if(s==null)return;
            using(var buffer=new MemoryStream()) {
                s.CopyTo(buffer);
                active=GCHandle.Alloc(buffer.ToArray(),GCHandleType.Pinned);
                // ASYNC | NODEFAULT | MEMORY. The short waiting loop only plays during long jobs.
                if(!PlaySound(active.AddrOfPinnedObject(),IntPtr.Zero,7u+(name=="hold"?8u:0u)))active.Free();
            }
        }
    }
    public void Dispose(){Stop();}
}

sealed partial class Press : Control {
    readonly Timer frames=new Timer{Interval=32};
    readonly Effects sound=new Effects();
    readonly Stopwatch watch=Stopwatch.StartNew();
    readonly ArcadeButton toggle;
    readonly Bitmap plate=new Bitmap(920,194);
    public Func<double> Clock;
    double start,release;
    bool armed,waiting,done,success,holding;
    string result="";
    static Color H(int x){return Color.FromArgb(x>>16,(x>>8)&255,x&255);}
    static readonly Color dark=H(0x080b20),cyan=H(0x56fcff),hot=H(0xff467a),gold=H(0xffdb41),leaf=H(0xbaff46),shell=H(0x202645);
    ArcadeButton Key(int x,Color bg,Color fg,string text,EventHandler click) {
        var b=new ArcadeButton{Text=text,Face=bg,ForeColor=fg,BackColor=shell,Font=new Font("Segoe UI",14,FontStyle.Bold,GraphicsUnit.Pixel)};
        b.SetBounds(x,146,142,38);b.Click+=click;Controls.Add(b);return b;
    }
    public Press() {
        Clock=()=>watch.Elapsed.TotalSeconds;
        DoubleBuffered=true;
        SetBounds(0,224,920,194);
        using(var g=Graphics.FromImage(plate))Backdrop(g);
        toggle=Key(755,H(0x303e66),cyan,"",(s,e)=>{sound.Toggle();ShowMute();});
        ShowMute();
        frames.Tick+=(s,e)=>{
            double now=Clock();Advance(now);
            var f=FindForm();
            if(f!=null && f.WindowState!=FormWindowState.Minimized && (armed || f.ContainsFocus))Invalidate();
        };
        frames.Start();
    }
    void ShowMute(){toggle.Text=sound.muted?"SOUND   OFF":"SOUND   ON";toggle.ForeColor=sound.muted?Color.Silver:cyan;}
    public void Begin() {
        start=Clock();armed=true;done=waiting=holding=false;
        result="";
        sound.Play("charge");
        Invalidate();
    }
    public void End(bool ok,string text) {
        if(!armed)return;
        success=ok;result=text;waiting=true;
        release=ok?Math.Max(start+1.8,Clock()):Clock();
        Advance(Clock());
    }
    void Advance(double now) {
        if(!armed)return;
        if(!done && waiting && now>=release){
            done=true;
            sound.Play(success?"fit":"jam");
        }else if(!done && !holding && now-start>=1.8){
            holding=true;sound.Play("hold");
        }
        if(done && now-release>(success?2.16:1.3)) {
            armed=false;Invalidate();
        }
    }
    protected override void Dispose(bool disposing) {
        if(disposing){frames.Dispose();sound.Dispose();plate.Dispose();deck.Dispose();}
        base.Dispose(disposing);
    }
    protected override void OnPaint(PaintEventArgs e) {
        var g=e.Graphics;
        double now=Clock();Advance(now);
        double t=armed?now-start:0;
        double end=armed&&done?now-release:-1;
        Render(g,now,t,end);
    }
    static float Wave(double x){return (float)Math.Sin(x);}
    static float Limit(double x){return (float)Math.Max(0,Math.Min(1,x));}
    static float Smooth(double x){float f=Limit(x);return f*f*(3-2*f);}
    static void Box(Graphics g,Color c,float x,float y,float w,float h){
        using(var b=new SolidBrush(c))g.FillRectangle(b,x,y,w,h);
    }
    static void Edge(Graphics g,Color c,float w,float x1,float y1,float x2,float y2){
        using(var p=new Pen(c,w))g.DrawLine(p,x1,y1,x2,y2);
    }
    static void Oval(Graphics g,Color c,float x,float y,float rx,float ry){
        using(var b=new SolidBrush(c))g.FillEllipse(b,x-rx,y-ry,rx*2,ry*2);
    }
    static void Poly(Graphics g,Color c,params float[] xy){
        var points=new PointF[xy.Length/2];
        for(int i=0;i<points.Length;i++)points[i]=new PointF(xy[2*i],xy[2*i+1]);
        using(var b=new SolidBrush(c))g.FillPolygon(b,points);
    }
    static void Label(Graphics g,string s,float x,float y,float size,Color c,string face="Consolas") {
        using(var f=new Font(face,size,face=="Impact"?FontStyle.Regular:FontStyle.Bold,GraphicsUnit.Pixel))
        using(var b=new SolidBrush(c))
        using(var format=new StringFormat{Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center})
            g.DrawString(s,f,b,x,y,format);
    }
    static void Screw(Graphics g,int x,int y) {
        Oval(g,dark,x,y,5,5);Oval(g,H(0x8595b7),x,y,3,3);
        Edge(g,dark,1.6f,x-2,y+2,x+2,y-2);
    }
    static void Hazard(Graphics g,int x,int y,int n) {
        Box(g,dark,x,y,n*18+6,10);
        for(int i=0;i<n;i++){int a=x+18*i;Poly(g,gold,a,y+10,a+6,y,a+15,y,a+9,y+10);}
    }
    static void Backdrop(Graphics g) {
        g.SmoothingMode=SmoothingMode.AntiAlias;
        g.Clear(dark);
        using(var b=new LinearGradientBrush(new Rectangle(0,0,920,194),H(0x0d1230),H(0x482579),90f))
            g.FillRectangle(b,180,2,560,190);
        for(int x=184;x<740;x+=16)Edge(g,H(0x383276),1,x,1,x,190);
        for(int y=0;y<194;y+=16)Edge(g,H(0x383276),1,183,y,738,y);
        for(int i=0;i<24;i++){
            double a=i*Math.PI/12;
            Poly(g,Color.FromArgb(27,94,130,255),460,103,460+321*Wave(a),103+135*Wave(a+1.571),460+321*Wave(a+.065),103+135*Wave(a+1.636));
        }
        for(int k=0;k<2;k++){
            int x=k==0?0:732;
            Box(g,dark,x,0,188,194);Box(g,H(0x516187),x+4,4,180,186);Box(g,shell,x+6,7,176,181);
            Screw(g,x+15,16);Screw(g,x+173,16);Screw(g,x+15,179);Screw(g,x+173,179);
            Hazard(g,x+38,7,6);
            Box(g,H(0x080e22),x+17,25,154,115);
            Box(g,H(0x637799),x+17,139,154,2);
        }
        // Arced, backlit voltmeter with red overload band.
        Oval(g,H(0x67617b),94,86,68,53);Oval(g,dark,94,86,65,51);
        Oval(g,H(0xffe8ac),94,86,61,47);
        for(int i=0;i<=36;i++){
            double a=-1.12+i*2.24/36;
            float x=Wave(a),y=-Wave(a+Math.PI/2),r=i%6==0?49:56;
            Edge(g,i>26?H(0xdd2144):dark,2.6f,94+r*x,110+r*y,94+63*x,110+63*y);
        }
        Label(g,"kV",94,82,15,dark,"Arial");Label(g,"0",52,99,10,dark);Label(g,"MAX",134,99,10,H(0xbf1538));
        Label(g,"VOLTAGE",94,164,18,gold);
        // Oscilloscope.
        Box(g,H(0x164154),754,30,144,82);Box(g,H(0x03202c),757,33,138,76);
        for(int i=0;i<12;i++)Edge(g,H(0x14434b),1,759+12*i,33,759+12*i,109);
        for(int i=0;i<7;i++)Edge(g,H(0x14434b),1,757,35+12*i,895,35+12*i);
        Label(g,"CH 1",779,44,11,H(0x60eac6));
        for(int i=0;i<2;i++){
            int x=i==0?188:618;
            Hazard(g,x,4,6);Hazard(g,x,180,6);
        }
        Box(g,cyan,0,0,460,3);Box(g,gold,460,0,460,3);
    }
}
