// SPDX-License-Identifier: GPL-3.0-or-later
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using System.Reflection;

sealed class ArcadeButton : Button {
    bool hover,pressed;
    public Color Face;
    public ArcadeButton() {
        FlatStyle=FlatStyle.Flat; FlatAppearance.BorderSize=0;
        Cursor=Cursors.Hand;DoubleBuffered=true;
    }
    protected override void OnMouseEnter(EventArgs e){hover=true;Invalidate();base.OnMouseEnter(e);}
    protected override void OnMouseLeave(EventArgs e){hover=false;pressed=false;Invalidate();base.OnMouseLeave(e);}
    protected override void OnMouseDown(MouseEventArgs e){pressed=true;Invalidate();base.OnMouseDown(e);}
    protected override void OnMouseUp(MouseEventArgs e){pressed=false;Invalidate();base.OnMouseUp(e);}
    protected override void OnPaint(PaintEventArgs e) {
        var g=e.Graphics;
        g.Clear(BackColor);
        g.SmoothingMode=SmoothingMode.AntiAlias;
        int w=Width-2,h=Height-4,y=pressed?3:1;
        var points=new[]{new Point(9,y),new Point(w,y),new Point(w,h-7),new Point(w-8,h),new Point(1,h),new Point(1,8+y)};
        var fill=Enabled?(hover?ControlPaint.Light(Face,.23f):Face):Color.FromArgb(30,40,65);
        var edge=Enabled?(Focused||hover?Color.White:Face.R>220?Face:Color.FromArgb(83,121,172)):Color.FromArgb(52,67,97);
        using(var pen=new Pen(edge,1.6f))
        using(var brush=new SolidBrush(fill)) {
            g.FillPolygon(brush,points);g.DrawPolygon(pen,points);
        }
        TextRenderer.DrawText(g,Text,Font,new Rectangle(0,y-1,Width,h),Enabled?ForeColor:Color.FromArgb(128,147,175),
            TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter|TextFormatFlags.NoPadding);
    }
}
internal sealed partial class App {
    static Color Hex(int x){return Color.FromArgb(x>>16,(x>>8)&255,x&255);}
    static readonly Color Ink=Hex(0x0b1228),Card=Hex(0x15213f),Light=Hex(0xb3c7e6),Cyan=Hex(0x4adfff),Mint=Hex(0xaff270),Gold=Hex(0xffd346),Blue=Hex(0x253d6c);
    static Font Type(string family,int px,FontStyle style) {return new Font(family,px,style,GraphicsUnit.Pixel);}
    static Image Picture(string file){
        using(var input=Assembly.GetExecutingAssembly().GetManifestResourceStream(file))
        using(var img=Image.FromStream(input))return new Bitmap(img);
    }
    readonly Image banner=Picture("banner.png"),dmg=Picture("dmg.png"),color=Picture("color.png");
    readonly Timer sparkle=new Timer{Interval=55};
    readonly Point[] stars={new Point(249,34),new Point(671,191),new Point(868,58),new Point(176,195)};
    int phase;
    void Animate(){
        sparkle.Tick+=(s,e)=>{
            if(trim>0)return;
            if(WindowState==FormWindowState.Minimized || !Visible || !ContainsFocus)return;
            phase=(phase+1)%104;
            var pt=stars[phase/26];
            Invalidate(new Rectangle(pt.X-20,pt.Y-20,40,40));
        };
        sparkle.Start();
    }
    protected override void Dispose(bool disposing) {
        if(disposing){pathsTip.Dispose();sparkle.Dispose();tick.Dispose();banner.Dispose();dmg.Dispose();color.Dispose();}
        base.Dispose(disposing);
    }
    static void Fill(Graphics g,Color c,int x,int y,int w,int h){
        using(var b=new SolidBrush(c))g.FillRectangle(b,x,y,w,h);
    }
    static void Print(Graphics g,string s,Color c,int x,int y,int size,bool bold=true,string family="Segoe UI"){
        using(var f=Type(family,size,bold?FontStyle.Bold:FontStyle.Regular))
            TextRenderer.DrawText(g,s,f,new Point(x,y),c,TextFormatFlags.PreserveGraphicsTranslateTransform|TextFormatFlags.NoPadding|TextFormatFlags.NoPrefix);
    }
    void Preview(Graphics g,int x,Image image,bool mono){
        var accent=mono?Mint:Cyan;
        Fill(g,Card,x,541,426,83);
        Fill(g,accent,x,541,4,83);
        g.InterpolationMode=InterpolationMode.NearestNeighbor;
        g.PixelOffsetMode=PixelOffsetMode.Half;
        g.DrawImage(image,new Rectangle(x+14,546,104,73));
        g.PixelOffsetMode=PixelOffsetMode.Default;
        Print(g,mono?"GAME BOY":"GAME BOY COLOR",accent,x+133,548,20,true,"Arial");
        Print(g,mono?"DMG bezel   /   Six LCD palettes":"Automatic colour   /   Six cases",Color.White,x+133,573,14);
        Print(g,mono?"START + C   Change palette":"START + C   Case colour",Light,x+133,596,14);
    }
    protected override void OnPaint(PaintEventArgs e) {
        base.OnPaint(e);
        var g=e.Graphics;
        if(e.ClipRectangle.Y<224-trim){
            g.InterpolationMode=InterpolationMode.HighQualityBicubic;
            int bw=920*(224-trim)/224;g.DrawImage(banner,new Rectangle((920-bw)/2,0,bw,224-trim));
            var p=stars[phase/26];int r=(int)(18*Math.Sin(Math.PI*(phase%26)/25));
            if(trim==0 && r>5) {
                g.SmoothingMode=SmoothingMode.AntiAlias;
                g.FillPolygon(Brushes.White,new[]{new Point(p.X-r,p.Y),new Point(p.X-2,p.Y-2),new Point(p.X,p.Y-r),
                    new Point(p.X+2,p.Y-2),new Point(p.X+r,p.Y),new Point(p.X+2,p.Y+2),new Point(p.X,p.Y+r),new Point(p.X-2,p.Y+2)});
            }
            if(e.ClipRectangle.Bottom<=224-trim)return;
        }
        g.TranslateTransform(0,-trim);
        Fill(g,Card,24,422,872,68);
        g.SmoothingMode=SmoothingMode.AntiAlias;
        using(var pen=new Pen(Cyan,3){LineJoin=LineJoin.Round,StartCap=LineCap.Round,EndCap=LineCap.Round}){
            g.DrawLines(pen,new[]{new Point(45,473),new Point(45,437),new Point(61,437),new Point(68,444),new Point(92,444),new Point(92,473),new Point(45,473)});
            g.DrawLine(pen,68,450,68,465);g.DrawLines(pen,new[]{new Point(61,459),new Point(68,466),new Point(75,459)});
        }
        Print(g,"Drop games or folders here",Color.White,112,427,23);
        Print(g,"GB, GBC and ZIP files   •   Includes subfolders",Light,113,460,15,false);
        Print(g,"PARENT FOLDER",Cyan,25,507,14);
        Fill(g,Card,164,498,606,37);
        Fill(g,Blue,164,533,606,2);
        g.TranslateTransform(0,68);
        if(!list.Visible){Preview(g,24,dmg,true);Preview(g,470,color,false);}
        Fill(g,busy?Gold:Mint,26,639,8,8);
        Print(g,"MEGA EVERDRIVE PRO    /    v2.3",Cyan,25,657,12);
        Print(g,"Battery saves are experimental. Test before relying on them.",Light,229,657,12,false);
    }
}

