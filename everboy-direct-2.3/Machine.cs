// SPDX-License-Identifier: GPL-3.0-or-later
using System;
using System.Drawing;
using System.Drawing.Drawing2D;

sealed partial class Press {
    static void Instruments(Graphics g,double now,float power) {
        double a=-.98+power*2.04+.06*Wave(now*7)+.03*Wave(now*12);
        Edge(g,H(0xc92a38),3,94,110,94+58*Wave(a),110-58*Wave(a+1.571));
        Oval(g,dark,94,110,8,8);Oval(g,H(0xffaa43),94,110,4,4);
        var points=new PointF[137];
        for(int i=0;i<137;i++){
            double w=i*.118+now*(3+power*6);
            points[i]=new PointF(758+i,72+(10+power*14)*Wave(w)*(1+.16f*Wave(w*3))+5*Wave(i*.25-now*5)+power*4*Wave(w*11));
        }
        using(var glow=new Pen(Color.FromArgb(60,65,255,160),6))
        using(var line=new Pen(H(0x79ffad),2)) {g.DrawLines(glow,points);g.DrawLines(line,points);}
        for(int i=0;i<16;i++) {
            Color c=i>12?hot:i>8?gold:leaf;
            Box(g,i<3+power*13+1.3*Wave(now*6)?c:H(0x223458),757+i*8.7f,119,6,11);
        }
    }
    static void Tower(Graphics g,int x,Color c,double time,float power) {
        int dir=x<460?-1:1;
        var curves=new PointF[]{new PointF(x,141),new PointF(x,185),new PointF(x+52*dir,183),new PointF(x+70*dir,106)};
        using(var p=new Pen(dark,17))g.DrawBeziers(p,curves);
        using(var p=new Pen(c,7))g.DrawBeziers(p,curves);
        using(var p=new Pen(H(0x363e68),3))g.DrawBeziers(p,curves);
        Box(g,dark,x-36,140,72,30);Box(g,H(0x515b88),x-32,144,64,20);
        Box(g,H(0x283254),x-28,150,56,13);
        Screw(g,x-22,154);Screw(g,x+22,154);
        Box(g,c,x-11,153,22,5);
        Box(g,dark,x-15,54,30,90);Box(g,H(0x9e84bc),x-8,54,16,90);
        for(int j=0;j<8;j++) {
            int y=132-9*j;
            float b=Wave(time*5-j*1.24);
            Oval(g,dark,x,y+2,25,7);
            Oval(g,H(0x36416b),x,y,23,5);
            Oval(g,Color.FromArgb((int)(132+65*b+56*power),c),x,y-1,23,3);
            Box(g,Color.FromArgb(182,255,255,255),x-15,y-2,9,2);
        }
        Oval(g,Color.FromArgb(50,c),x,52,35+10*power,35+10*power);
        Oval(g,dark,x,52,24,23);Oval(g,c,x,52,21,20);
        Oval(g,H(0x303b72),x,52,18,17);Oval(g,c,x-3,48,15,13);
        Oval(g,Color.White,x-8,43,6,4);
        Edge(g,Color.White,2,x+8,62,x+13,56);
    }
    static void Arc(Graphics g,int x,int y,int dest,int dy,Color c,int seed,float v) {
        var random=new Random(seed);
        var points=new PointF[17];
        int strength=3+(int)(v*17);
        for(int i=0;i<=16;i++){
            float f=i/16f;
            points[i]=new PointF(x+(dest-x)*f,y+(dy-y)*f+((i==0||i==16)?0:random.Next(-strength,strength)));
        }
        using(var glow=new Pen(Color.FromArgb((int)(30+45*v),c),5+5*v){LineJoin=LineJoin.Round})
        using(var line=new Pen(c,1.6f+2*v){LineJoin=LineJoin.Round}){
            g.DrawLines(glow,points);g.DrawLines(line,points);
            if(v>.45)g.DrawLines(Pens.White,points);
            if(v>.32) {
                int dir=dest>x?1:-1;
                for(int i=3;i<=12;i+=7){
                    PointF p=points[i];
                    float j=i==3?-1:1;
                    g.DrawLines(line,new[]{p,new PointF(p.X+18*dir,p.Y+10*j),new PointF(p.X+14*dir,p.Y+14*j),new PointF(p.X+27*dir,p.Y+22*j)});
                }
            }
        }
    }
    // The slot centre is (185,37) in the illustrated case.
    readonly Bitmap deck=LoadDeck();
    static Bitmap LoadDeck(){
        using(var input=System.Reflection.Assembly.GetExecutingAssembly().GetManifestResourceStream("mk1.png"))
        using(var image=Image.FromStream(input))return new Bitmap(image);
    }
    void Deck(Graphics g) {
        var state=g.Save();
        g.InterpolationMode=InterpolationMode.HighQualityBicubic;
        g.PixelOffsetMode=PixelOffsetMode.Half;
        g.DrawImage(deck,new Rectangle(275,82,348,112));
        g.Restore(state);
    }
    static void Cartridge(Graphics g,float bottom,int stage,float angle,bool fit) {
        var state=g.Save();
        g.SetClip(new Rectangle(362,0,196,119),CombineMode.Intersect);
        g.TranslateTransform(460,bottom);g.RotateTransform(angle);
        float w=stage==0?45:stage==1?42:39;
        Poly(g,dark,-w,-81,w-11,-81,w,-70,w,0,-w,0);
        Poly(g,H(0x999fbc),-w+3,-78,w-12,-78,w-3,-69,w-3,-4,-w+3,-4);
        Poly(g,H(0xe8e6e9),-w+4,-77,w-13,-77,w-7,-70,w-7,-9,-w+4,-9);
        Box(g,H(0xacb0c5),-32,-73,64,11);
        Label(g,fit?"FITTED!":"EVERBOY",0,-67,10,dark,"Arial");
        for(int i=0;i<3;i++) {
            Box(g,H(0x6d799b),-w+3,-73+i*4,6,2);Box(g,H(0x6d799b),w-9,-67+i*4,6,2);
        }
        Box(g,dark,-31,-59,62,44);Box(g,fit?leaf:H(0xaad936),-28,-56,56,38);
        Poly(g,H(0xcff959),-28,-56,28,-56,-28,-25);
        Poly(g,dark,-1,-54,14,-54,3,-41,16,-41,-9,-19,-3,-34,-15,-34);
        Poly(g,gold,1,-52,9,-52,-2,-39,10,-39,-5,-26,0,-36,-11,-36);
        for(int j=0;j<12;j++)Box(g,gold,-29+j*5,-7,3,4);
        if(stage>0) {
            Poly(g,dark,-w,-43,-w+8,-37,-w+4,-34,-w+13,-26,-w,-29);
            Edge(g,dark,1,-w+10,-28,-w+18,-31);
        }
        if(stage>1) Poly(g,dark,w,-30,w-8,-33,w-5,-39,w-14,-46,w,-43);
        g.Restore(state);
    }
    static void Piston(Graphics g,float y) {
        Box(g,dark,435,0,50,y);Box(g,H(0x7782ae),440,0,40,y);
        Box(g,H(0xdad9f6),447,0,9,y);Box(g,H(0x414769),471,0,7,y);
        Box(g,dark,396,y-24,128,25);Box(g,H(0x596695),399,y-21,122,16);
        Hazard(g,403,(int)y-18,6);
        Box(g,H(0xe35453),409,y-5,102,3);
    }
}
