# REAL OR FAKE - draws the pictures for the menus (our own art, made from maths, nothing copied)
#   Stud.png   one see-through stud, repeated on every button and header. Light from the top left, the same shape as the studs in the world
#   Rays.png   turning rays behind a prize      Glow.png   soft round light      Stripes.png   slanted stripes for bars
#   Star.png   a white star with a thick edge: the stamp of the Grand Opening Kit. The menu colors it green or red
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File make_interface.ps1
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Face {
  static double Clamp(double v, double a, double b){ return v<a?a:(v>b?b:v); }
  static double Smooth(double a, double b, double x){ double t=Clamp((x-a)/(b-a),0,1); return t*t*(3-2*t); }
  static double Sd(double x, double y, double half, double corner){ double qx=Math.Abs(x)-(half-corner), qy=Math.Abs(y)-(half-corner);
    double ox=Math.Max(qx,0), oy=Math.Max(qy,0); return Math.Sqrt(ox*ox+oy*oy)+Math.Min(Math.Max(qx,qy),0)-corner; }
  delegate void Pixel(double x, double y, out double light, out double a); // light 1 = white, 0 = ink. a = how much covers
  static void Draw(string path, int size, Pixel fn){
    byte[] d=new byte[size*size*4]; int k=4;
    for(int py=0;py<size;py++) for(int px=0;px<size;px++){
      double sa=0, sl=0;
      for(int i=0;i<k*k;i++){ double l,a; fn((px+(i%k+0.5)/k)/size,(py+(i/k+0.5)/k)/size,out l,out a); sa+=a; sl+=l*a; }
      double al=sa/(k*k), li=sa>0?sl/sa:1; int o=(py*size+px)*4;
      // ink is navy, so shadows on colours never look dirty
      d[o+2]=(byte)Clamp(30+(255-30)*li,0,255); d[o+1]=(byte)Clamp(28+(255-28)*li,0,255); d[o]=(byte)Clamp(62+(255-62)*li,0,255); d[o+3]=(byte)Clamp(al*255,0,255);
    }
    using(var b=new Bitmap(size,size,PixelFormat.Format32bppArgb)){ var r=b.LockBits(new Rectangle(0,0,size,size),ImageLockMode.WriteOnly,b.PixelFormat); Marshal.Copy(d,0,r.Scan0,d.Length); b.UnlockBits(r); b.Save(path,ImageFormat.Png); }
  }
  static void StudAt(double x, double y, out double l, out double a){
    const double half=0.31, corner=0.10, bevel=0.075; double cu=x-0.5, cv=y-0.5, q=0.004;
    double sd=Sd(cu,cv,half,corner);
    double gx=(Sd(cu+q,cv,half,corner)-Sd(cu-q,cv,half,corner))/(2*q), gy=(Sd(cu,cv+q,half,corner)-Sd(cu,cv-q,half,corner))/(2*q);
    double lit=-(gx+gy)*0.7071; l=1; a=0;
    if(sd>0){ double s=1-Smooth(-0.03,0.12,Sd(cu-0.05,cv-0.05,half,corner)); l=0; a=0.24*s; return; }
    if(sd>-bevel){ if(lit>0){ l=1; a=0.10+0.42*lit; } else { l=0; a=0.30*-lit; if(a<0.02){ l=1; a=0.06; } } return; }
    l=1; a=0.115+0.05*(1-(cu+cv+0.5));
  }
  static double Star5(double x, double y, double r, double k){ // how far from the edge of a star with five points: r = its size, k = how deep the notches are. Below 0 = inside
    const double ax=0.809016994375, ay=-0.587785252292; x=Math.Abs(x); y=-y;
    double d=2*Math.Max(ax*x+ay*y,0); x-=d*ax; y-=d*ay;
    d=2*Math.Max(-ax*x+ay*y,0); x+=d*ax; y-=d*ay;
    x=Math.Abs(x); y-=r;
    double bx=-k*ay, by=k*ax-1, h=Clamp((x*bx+y*by)/(bx*bx+by*by),0,r), ex=x-bx*h, ey=y-by*h;
    return Math.Sqrt(ex*ex+ey*ey)*Math.Sign(y*bx-x*by);
  }
  public static void Make(string dir){
    Draw(dir+"\\Star.png",512,delegate(double x,double y,out double l,out double a){ double e=Star5(x-0.5,y-0.535,0.415,0.52)-0.06; l=1; a=e>0?0:(e>-0.062?1:(e>-0.085?0.12:0.3)); });
    Draw(dir+"\\Stud.png",64,StudAt);
    Draw(dir+"\\Rays.png",512,delegate(double x,double y,out double l,out double a){ double dx=x-0.5, dy=y-0.5, r=Math.Sqrt(dx*dx+dy*dy)*2, w=Math.Atan2(dy,dx)/(2*Math.PI)*12; w-=Math.Floor(w);
      double e=0.012/Math.Max(r,0.02); double ray=Smooth(0,e,w)*(1-Smooth(0.5-e,0.5,w)); l=1; a=ray*Smooth(0.05,0.3,r)*(1-Smooth(0.55,1.0,r))*0.9; });
    Draw(dir+"\\Glow.png",256,delegate(double x,double y,out double l,out double a){ double dx=x-0.5, dy=y-0.5, r=Math.Sqrt(dx*dx+dy*dy)*2; double t=Clamp(1-r,0,1); l=1; a=t*t*(3-2*t); });
    Draw(dir+"\\Stripes.png",64,delegate(double x,double y,out double l,out double a){ double w=x+y; w-=Math.Floor(w); l=1; a=0.22*Smooth(0,0.03,w)*(1-Smooth(0.47,0.5,w)); });
  }
}
'@
[Face]::Make($PSScriptRoot)
Get-ChildItem $PSScriptRoot -Filter *.png | ForEach-Object { "$($_.Name) $($_.Length)" }
