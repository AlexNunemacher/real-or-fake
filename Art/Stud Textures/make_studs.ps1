# Real or Fake - stud texture family generator (our own art, made from maths, nothing copied)
# Draws one stud design and builds matching materials from it: colour, normal (OpenGL) and roughness maps.
# Run:  powershell -ExecutionPolicy Bypass -File make_studs.ps1 [-Cells 8] [-Px 128]
param([int]$Cells = 8, [int]$Px = 128, [string]$Out = $PSScriptRoot, [string]$Only = "")

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public class StudTex {
  public int N = 8, PX = 128;
  // stud shape, all in cell units (1 = one stud cell)
  public double Half = 0.285, Corner = 0.085, Bevel = 0.06, Height = 0.085;
  // painted light: 0 = black, 1 = full part colour
  public double Base = 0.885, Top = 0.955, Light = 1.0, Dark = 0.50, Cast = 0.20, Grid = 0.94;
  // shadow colour: exponents below 1 keep that channel bright in the dark parts. Cool by default, warm for the plaza
  public double LeanR = 1.10, LeanG = 1.0, LeanB = 0.80;
  // every second tile is multiplied by this, so a checker changes hue and not only brightness
  public double AltR = 0.91, AltG = 0.93, AltB = 0.93;
  public void Preset(string pat){
    Half=0.285; Corner=0.085; Bevel=0.06; Height=0.085; Base=0.885; Top=0.955; Dark=0.50; Cast=0.20; Grid=0.94;
    LeanR=1.10; LeanG=1.0; LeanB=0.80; AltR=0.91; AltG=0.93; AltB=0.93;
    // for the collectibles: no normal map helps there, so the light is painted a little stronger than on the map
    if(pat=="Item"){ Half=0.30; Corner=0.085; Bevel=0.07; Base=0.89; Top=0.97; Dark=0.47; Cast=0.22; Grid=0.93; LeanR=1.0; LeanG=1.0; LeanB=0.9; }
    if(pat=="Plank"){ LeanR=0.80; LeanG=1.02; LeanB=1.22; }
    if(pat=="Brick"||pat=="Roof"){ LeanR=0.98; LeanG=1.0; LeanB=0.95; }
    if(pat=="Plaza"){ Height=0.05; Bevel=0.05; Base=0.925; Top=0.985; Dark=0.60; Cast=0.12; Grid=0.955; LeanR=0.62; LeanG=1.05; LeanB=1.45; AltR=0.985; AltG=0.925; AltB=0.83; }
    if(pat=="Tile"){ Height=0.05; Bevel=0.05; Base=0.915; Top=0.98; Dark=0.56; Cast=0.14; Grid=0.95; AltR=0.90; AltG=0.95; AltB=0.88; }
    if(pat=="Snow"){ Height=0.05; Bevel=0.05; Base=0.94; Top=1.0; Dark=0.52; Cast=0.10; Grid=0.96; LeanR=1.45; LeanG=1.0; LeanB=0.35; AltR=0.86; AltG=0.94; AltB=1.0; }
  }

  static double Clamp(double v, double a, double b){ return v<a?a:(v>b?b:v); }
  static double Smooth(double a, double b, double x){ double t=Clamp((x-a)/(b-a),0,1); return t*t*(3-2*t); }
  static double Lerp(double a, double b, double t){ return a+(b-a)*t; }
  static double Hash(int x, int y, int s){ unchecked { uint h=(uint)(x*374761393 + y*668265263 + s*1274126177); h=(h^(h>>13))*1274126177u; h^=h>>16; return (h & 0xFFFFFF)/(double)0xFFFFFF; } }
  int M(int a){ int r=a%N; return r<0?r+N:r; }

  // signed distance to the rounded square stud, negative inside
  double Sd(double x, double y){ double qx=Math.Abs(x)-(Half-Corner), qy=Math.Abs(y)-(Half-Corner);
    double ox=Math.Max(qx,0), oy=Math.Max(qy,0); return Math.Sqrt(ox*ox+oy*oy)+Math.Min(Math.Max(qx,qy),0)-Corner; }

  // block layout for a pattern: returns block rect and tint for a point in cell units
  static readonly int[,] Stone = {
    {0,0,3,2},{3,0,2,2},{5,0,3,2},
    {0,2,2,2},{2,2,3,2},{5,2,2,2},{7,2,1,2},
    {0,4,4,2},{4,4,2,2},{6,4,2,2},
    {0,6,2,2},{2,6,2,2},{4,6,4,2} };

  static bool IsTile(string p){ return p=="Tile"||p=="Plaza"||p=="Snow"; }
  void Block(string pat, double x, double y, out double bx, out double by, out double bw, out double bh, out double tint, out double groove, out double depth){
    bx=0; by=0; bw=N; bh=N; tint=1; groove=0; depth=0;
    int ix=(int)Math.Floor(x), iy=(int)Math.Floor(y);
    if(IsTile(pat)){ int cx=ix/4, cy=iy/4; bx=cx*4; by=cy*4; bw=4; bh=4; tint=1.0; groove=0.07; depth=0.035; }
    else if(pat=="Brick"){ int row=iy/2; int off=(row%2)*2; int c=(int)Math.Floor((x-off)/4.0); bx=c*4+off; by=row*2; bw=4; bh=2; tint=0.93+0.10*Hash(M((int)bx),row,3); groove=0.085; depth=0.07; }
    else if(pat=="Plank"){ int row=iy/2; int[] offs={0,5,2,6}; int off=offs[row%4]; int c=(int)Math.Floor((x-off)/8.0); bx=c*8+off; by=row*2; bw=8; bh=2; tint=0.92+0.11*Hash(M((int)bx),row,7); groove=0.07; depth=0.06; }
    else if(pat=="Roof"){ int row=iy/2; int off=row%2; int c=(int)Math.Floor((x-off)/2.0); bx=c*2+off; by=row*2; bw=2; bh=2; tint=0.94+0.09*Hash(M((int)bx),row,11); groove=0.06; depth=0.04; }
    else if(pat=="Stone"){ for(int k=0;k<Stone.GetLength(0);k++){ if(x>=Stone[k,0]&&x<Stone[k,0]+Stone[k,2]&&y>=Stone[k,1]&&y<Stone[k,1]+Stone[k,3]){ bx=Stone[k,0]; by=Stone[k,1]; bw=Stone[k,2]; bh=Stone[k,3]; tint=0.91+0.12*Hash(k,5,13); break; } } groove=0.095; depth=0.08; }
    else if(pat=="Leaf"){ tint=(0.95+0.08*Hash(ix/2,iy/2,17))*(0.95+0.08*Hash(ix,iy,19)); }
    else { tint=0.988+0.02*Hash(ix,iy,23); }
  }

  public double H(string pat, double x, double y){
    double W=N; x=((x%W)+W)%W; y=((y%W)+W)%W;
    double cu=x-Math.Floor(x)-0.5, cv=y-Math.Floor(y)-0.5;
    double sd=Sd(cu,cv); double h=Height*Smooth(0,Bevel,-sd);
    double bx,by,bw,bh,tint,g,dep; Block(pat,x,y,out bx,out by,out bw,out bh,out tint,out g,out dep);
    if(g>0){ double d=Math.Min(Math.Min(x-bx,bx+bw-x),Math.Min(y-by,by+bh-y)); h-=dep*(1-Smooth(g*0.35,g*1.35,d)); }
    if(pat=="Roof"){ double t=(y-by)/bh; h+=0.16*t; }
    return h;
  }

  public void Make(string pat, string dir, string name){
    Preset(pat);
    int S=N*PX; byte[] col=new byte[S*S*4], nor=new byte[S*S*4], rou=new byte[S*S*4];
    double e=1.0/PX;
    for(int py=0;py<S;py++) for(int px=0;px<S;px++){
      double v=0, r=0, nx=0, ny=0, nz=0; int k=(py*S+px)*4;
      // 2x2 samples keep every edge clean
      for(int s=0;s<4;s++){
        double x=(px+0.25+0.5*(s&1))*e, y=(py+0.25+0.5*(s>>1))*e;
        double cu=x-Math.Floor(x)-0.5, cv=y-Math.Floor(y)-0.5;
        double sd=Sd(cu,cv);
        double q=0.004; double gx=(Sd(cu+q,cv)-Sd(cu-q,cv))/(2*q), gy=(Sd(cu,cv+q)-Sd(cu,cv-q))/(2*q);
        double gl=Math.Sqrt(gx*gx+gy*gy)+1e-6; gx/=gl; gy/=gl;
        double lit=-(gx+gy)*0.7071;              // light comes from the top left
        double c=Base;
        // soft cast shadow to the lower right, only on the plate
        double ss=Sd(cu-0.055,cv-0.055); c*=1-Cast*(1-Smooth(-0.02,0.11,ss));
        // thin cell line, like plates pushed together
        double edge=0.5-Math.Max(Math.Abs(cu),Math.Abs(cv)); c*=Lerp(Grid,1,Smooth(0.006,0.03,edge));
        // stud top and its bevel
        double inside=Smooth(0.006,-0.006,sd);
        double bevel=1-Smooth(Bevel*0.55,Bevel*1.15,-sd);
        double edgeV=lit>0?Lerp(Top,Light,Smooth(0,0.55,lit)):Lerp(Top,Dark,Smooth(0,0.55,-lit));
        double studV=Lerp(Top,edgeV,bevel);
        c=Lerp(c,studV,inside);
        // crisp dark line hugging the shaded sides
        double line=Smooth(0.0,0.012,sd)*(1-Smooth(0.022,0.05,sd))*Smooth(0.05,0.6,-lit); c=Lerp(c,Dark*0.96,line*0.75);
        double bx,by,bw,bh,tint,g,dep; Block(pat,x,y,out bx,out by,out bw,out bh,out tint,out g,out dep);
        c*=tint; double rough=Lerp(0.62,0.46,inside);
        if(g>0){ double dl=x-bx, dr=bx+bw-x, dt=y-by, db=by+bh-y; double d=Math.Min(Math.Min(dl,dr),Math.Min(dt,db));
          double gr=1-Smooth(g*0.45,g*1.0,d); double mul=IsTile(pat)?0.86:0.60; c*=Lerp(1,mul,gr); rough=Lerp(rough,0.8,gr);
          // lit and shaded rims so each block looks bevelled
          double rim=(1-Smooth(g*1.0,g*1.9,d))*(1-gr); double sh=(d==dl||d==dt)?1.06:0.90; c*=Lerp(1,sh,rim); }
        if(pat=="Roof"){ double t=(y-by)/bh; c*=Lerp(0.80,1.05,Smooth(0,0.75,t)); }
        if(pat=="Plank"){ double gy2=y*PX; double n=Math.Sin(gy2*0.21+3.1*Math.Sin(x*0.785398))+0.6*Math.Sin(gy2*0.53+2.0*Math.Sin(x*1.570796+1.3)); c*=1+0.012*n; }
        v+=c; r+=rough;
        double dx=(H(pat,x+e*0.75,y)-H(pat,x-e*0.75,y))/(1.5*e), dy=(H(pat,x,y+e*0.75)-H(pat,x,y-e*0.75))/(1.5*e);
        double ax=-dx, ay=dy, az=1.0; double al=Math.Sqrt(ax*ax+ay*ay+az*az); nx+=ax/al; ny+=ay/al; nz+=az/al;
      }
      v=Clamp(v/4,0,1); r/=4; double nl=Math.Sqrt(nx*nx+ny*ny+nz*nz); nx/=nl; ny/=nl; nz/=nl;
      // darker tones lean cool, so shadows read as coloured light instead of dirt
      double R=Math.Pow(v,LeanR), G=Math.Pow(v,LeanG), B=Math.Pow(v,LeanB);
      if(IsTile(pat)){ int tx=(int)(px*e)/4, ty=(int)(py*e)/4; if(((tx+ty)&1)==1){ R*=AltR; G*=AltG; B*=AltB; } }
      col[k]=(byte)Math.Round(255*B); col[k+1]=(byte)Math.Round(255*G); col[k+2]=(byte)Math.Round(255*R); col[k+3]=255;
      nor[k]=(byte)Math.Round(127.5+127.5*nz); nor[k+1]=(byte)Math.Round(127.5+127.5*ny); nor[k+2]=(byte)Math.Round(127.5+127.5*nx); nor[k+3]=255;
      byte rb=(byte)Math.Round(255*r); rou[k]=rb; rou[k+1]=rb; rou[k+2]=rb; rou[k+3]=255;
    }
    Save(col,S,dir+"\\"+name+"_color.png"); Save(nor,S,dir+"\\"+name+"_normal.png"); SaveSmall(rou,S,256,dir+"\\"+name+"_rough.png");
  }
  static void SaveSmall(byte[] d, int S, int T, string f){ int q=S/T; byte[] o=new byte[T*T*4]; for(int y=0;y<T;y++) for(int x=0;x<T;x++){ int a=0; for(int j=0;j<q;j++) for(int i=0;i<q;i++) a+=d[((y*q+j)*S+(x*q+i))*4]; byte b=(byte)(a/(q*q)); int k=(y*T+x)*4; o[k]=b;o[k+1]=b;o[k+2]=b;o[k+3]=255; } Save(o,T,f); }
  static void Save(byte[] d, int S, string f){ using(Bitmap b=new Bitmap(S,S,PixelFormat.Format32bppArgb)){ BitmapData bd=b.LockBits(new Rectangle(0,0,S,S),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(d,0,bd.Scan0,d.Length); b.UnlockBits(bd); using(Bitmap c=b.Clone(new Rectangle(0,0,S,S),PixelFormat.Format24bppRgb)){ c.Save(f,ImageFormat.Png); } } }
}
"@

$t = New-Object StudTex; $t.N = $Cells; $t.PX = $Px
$all = @('Plain','Plaza','Tile','Snow','Brick','Plank','Roof','Stone','Leaf')
if ($Only) { $all = $Only -split ',' }
foreach ($p in $all) { $sw = [Diagnostics.Stopwatch]::StartNew(); $t.Make($p, $Out, "Stud$p"); "Stud$p done in $([int]$sw.Elapsed.TotalSeconds) s" }
