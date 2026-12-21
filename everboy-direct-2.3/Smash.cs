// SPDX-License-Identifier: GPL-3.0-or-later
using System;
using System.Drawing;
using System.Drawing.Drawing2D;

sealed partial class Press {
    static void Shrapnel(Graphics g,double age,int hit) {
        if(age<0 || age>.92)return;
        var rnd=new Random(239+hit);
        for(int i=0;i<18+hit*9;i++){
            float dir=(i&1)==0?-1:1;
            double dt=age-rnd.NextDouble()*.055;
            float x=460+dir*(35+(float)dt*rnd.Next(170,590));
            float y=112+(float)(dt*(dt*706-rnd.Next(130,425)));
            float size=rnd.Next(4,12);
            if(dt<0 || x<190 || x>730 || y>199)continue;
            var save=g.Save();
            g.TranslateTransform(x,y);g.RotateTransform((float)(dt*dir*(320+16*i)));
            if(i%5==0) {
                Box(g,dark,-4,-6,8,15);Box(g,H(0xc4d4fc),-2,-4,4,11);
                Box(g,dark,-7,-8,14,7);Box(g,Color.White,-5,-7,10,3);
                for(int j=0;j<3;j++)Edge(g,H(0x616582),1,-2,3*j-1,2,3*j-2);
            }else {
                Poly(g,dark,-size,-2,0,-size,size,2,1,size-1);
                Poly(g,new[]{gold,Color.White,hot,leaf,H(0xafb6ed),cyan}[i%6],-size+2,-2,0,-size+2,size-3,1,1,size-4);
            }
            g.Restore(save);
        }
    }
    static void Burst(Graphics g,string text,float x,float y,float scale,float rotation,Color c) {
        if(scale<.01f)return;
        var s=g.Save();
        g.TranslateTransform(x,y);g.RotateTransform(rotation);g.ScaleTransform(scale,scale);
        var points=new PointF[28];
        for(int i=0;i<28;i++) {
            double a=i*Math.PI/14;
            float r=i%2==0?1.11f:.70f;
            points[i]=new PointF(85*r*Wave(a+1.571),40*r*Wave(a));
        }
        using(var black=new Pen(dark,8){LineJoin=LineJoin.Bevel})
        using(var white=new Pen(Color.White,3))
        using(var brush=new SolidBrush(c)){
            g.FillPolygon(brush,points);g.DrawPolygon(black,points);g.DrawPolygon(white,points);
        }
        using(var path=new GraphicsPath())
        using(var typeface=new Font("Impact",12))
        using(var family=typeface.FontFamily)
        using(var style=new StringFormat{Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center})
        using(var stroke=new Pen(dark,5){LineJoin=LineJoin.Round}) {
            path.AddString(text,family,0,text.Length>7?29:35,new PointF(0,-1),style);
            g.DrawPath(stroke,path);g.FillPath(Brushes.White,path);
        }
        g.Restore(s);
    }
    static float Stroke(double age,float distance) {
        if(age<-.125 || age>.34)return 0;
        if(age<0)return distance*(float)Math.Pow(1+age/.125,2);
        return distance*(1-Smooth(age/.34));
    }
    void Render(Graphics g,double now,double t,double end) {
        bool jam=end>=0 && !success,fit=end>=.16 && success;
        double a=t-.40,b=t-1.10,d=end-.16;
        int hit=!armed?0:fit?3:b>=0?2:a>=0?1:0;
        double age=hit==1?a:hit==2?b:hit==3?d:100;
        float shock=Limit(1-age/.26);
        float power=armed?(end<0?Limit(.17+t*.43):1-Limit(end/1.3)):.12f+.05f*Wave(3*now);
        if(jam){power=0;shock=0;}
        g.DrawImageUnscaled(plate,0,0);
        g.SmoothingMode=SmoothingMode.AntiAlias;
        Instruments(g,now,Math.Min(1,power+.68f*shock));
        var s=g.Save();
        g.SetClip(new Rectangle(188,3,544,191),CombineMode.Intersect);
        if(shock>0) {
            for(int i=0;i<26;i++){
                double r=i*Math.PI/13;
                float dx=Wave(r),dy=Wave(r+Math.PI/2);
                Poly(g,Color.FromArgb((int)(shock*212),i%2==0?gold:Color.White),
                    460+dx*48,112+dy*17,460+dx*298,112+dy*139,460+Wave(r+.09)*298,112+Wave(r+1.661)*139);
            }
        }
        Tower(g,258,cyan,now,power);Tower(g,662,hot,now+.65,power);
        var machine=g.Save();
        g.TranslateTransform(shock*5*Wave(age*143),shock*4*Wave(age*172));
        Deck(g);
        float bottom=102+4*Wave(now*3);
        float y=-2;
        if(armed){
            bottom=100+Stroke(a,23)+Stroke(b,27)+6*Smooth(a/.21)+5*Smooth(b/.21);
            if(end>=0 && success) bottom+=42*Smooth((end-.04)/.12)-5*Smooth((end-.16)/.15);
            y=bottom-81-25*(1-Smooth(t/.26));
            if(end>=0)y-=75*Smooth((end-.24)/.33);
            if(jam)bottom-=27*Wave(end*9)*Limit(1-end);
            if(end>1.7)bottom-=(bottom-102)*Smooth((end-1.7)/.4);
        }
        if(!fit && !jam) {
            int flick=(int)(now*(7+power*12));
            Arc(g,277,52,421,(int)bottom-42,cyan,flick,power);
            Arc(g,643,52,499,(int)bottom-42,hot,flick+113,power);
        }
        Cartridge(g,bottom,end>1.87?0:hit,jam?19*Wave(8*end):armed?shock*4*Wave(age*90):2*Wave(now*2),fit&&end<1.87);
        if(armed && y>0)Piston(g,y);
        if(fit && end<1.77){
            Box(g,leaf,421,116,78,3);
            Oval(g,leaf,460,144,2.5f,2.5f);
        }
        g.Restore(machine);
        if(armed) {
            Shrapnel(g,a,1);Shrapnel(g,b,2);
            if(fit)Shrapnel(g,d,3);
            if(jam)Burst(g,"OOPS!",460,56,Smooth(end/.10)*Limit((1.3-end)*5),-7,hot);
            else if(hit>0 && hit<3 && age<.50) {
                float scale=(.72f+.38f*Wave(Math.Min(.5,age*5)*Math.PI))*Limit((.50-age)*7);
                Burst(g,hit==1?"WHAM!":"KRUNCH!",hit==1?343:572,61,scale,hit==1?-12:10,hit==1?hot:gold);
            }else if(fit){
                float scale=(1+.13f*Wave(d*14)*Limit(1-d*2))*Smooth(d/.085)*Limit((1.91-end)*4);
                Burst(g,"IT FITS!",460,49,scale,-6,hot);
                if(end>.45 && end<1.88){
                    Box(g,dark,520,83,129,22);
                    Label(g,result,584,94,14,leaf);
                }
            }
        }
        g.Restore(s);
    }
}
