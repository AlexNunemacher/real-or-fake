# Real or Fake - sky generator (our own art, made from maths, nothing copied)
# Paints two cartoon skyboxes, Day and Night, plus Sun.png and Moon.png.
# Run:  powershell -ExecutionPolicy Bypass -File make_sky.ps1 [-Look Day|Night|All] [-Size 1024] [-Preview]
#
# One function, Colour(direction), is asked for every pixel of every face, so the edges always match.
# World: +X east, +Y up, +Z south. Every face is drawn as seen from INSIDE the cube, upright:
#   Ft looks to -Z, right = +X      Rt looks to +X, right = +Z
#   Bk looks to +Z, right = -X      Lf looks to -X, right = -Z
#   Up looks to +Y, right = +X, its BOTTOM edge joins the TOP edge of Ft
#   Dn looks to -Y, right = +X, its TOP edge joins the BOTTOM edge of Ft
param(
  [ValidateSet('Day','Night','All')][string]$Look = 'All',
  [int]$Size = 1024,
  [switch]$Preview
)
# If Up or Dn sits wrong in Studio, turn that picture here: 0, 90, 180 or 270 degrees clockwise
$UpRotation = 0
$DnRotation = 0

$code = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

public class Rng {
  uint s;
  public Rng(int seed){ unchecked { s=(uint)seed*2654435761u+12345u; } if(s==0) s=1; for(int i=0;i<6;i++) N(); }
  public double N(){ s^=s<<13; s^=s>>17; s^=s<<5; return (s>>8)/16777216.0; }
  public double R(double a, double b){ return a+(b-a)*N(); }
}

// one heap of puffs. All numbers are degrees on the sky
public class Mound {
  public List<double[]> P=new List<double[]>();   // puffs: x, y, half width, up, down
  public List<double[]> W=new List<double[]>();   // hanging circles that end the white: x, y, r
  public List<double[]> B=new List<double[]>();   // hanging circles that end the blue
  public double L,R,Base,K; public double[] Fill; // body under the puffs
  public double X0,X1,Y0,Y1;
}

public class Thing { public double[] F,R,U; public double Reach; }   // place on the sky: forward, right, up

public class Cloud : Thing {
  public bool Bank; public double Az,El,Side,Size,Haze,Sx,Sy;
  public List<Mound> M=new List<Mound>();         // back to front
  public double X0=1e9,X1=-1e9,Y0=1e9,Y1=-1e9;
}
public class Star : Thing { public bool Spark; public double S,A; public double[] Col; }

public class SkyPainter {
  const double D2R=Math.PI/180, R2D=180/Math.PI;
  // ---------------------------------------------------------------- look
  public double[] Top={40,140,245}, Mid={92,186,255}, Hor={190,232,255}, Low={158,214,252};   // sky at 90, 30, 0 and -90 degrees
  public double[][] Tone={ new double[]{255,252,246}, new double[]{206,228,250}, new double[]{176,204,240} };   // cloud top, lower part, base
  public double[] Rim=null;          // light line round clouds near the horizon, night only
  public double SunAz=225;           // the light comes from here (0 = north, 90 = east), so clouds are shaded to match

  public List<Cloud> C=new List<Cloud>(); public List<Star> S=new List<Star>();
  const int GN=48; int[][] grid;
  static ParallelOptions PO=new ParallelOptions{ MaxDegreeOfParallelism=4 };

  static double Clamp(double v,double a,double b){ return v<a?a:(v>b?b:v); }
  static double Smooth(double a,double b,double x){ double t=Clamp((x-a)/(b-a),0,1); return t*t*(3-2*t); }
  static double Lerp(double a,double b,double t){ return a+(b-a)*t; }

  // ---------------------------------------------------------------- gradient: one smooth curve through zenith, 30 degrees and horizon
  static double Curve(double e,double h,double m,double t){
    double d0=(m-h)/30, d1=(t-m)/60, s=0;
    if(d0*d1>0) s=270/(150/d0+120/d1);
    if(e<30){ double q=e/30; return (2*q*q*q-3*q*q+1)*h+(3*q*q-2*q*q*q)*m+(q*q*q-q*q)*30*s; }
    double p=(e-30)/60; return (2*p*p*p-3*p*p+1)*m+(p*p*p-2*p*p+p)*60*s+(3*p*p-2*p*p*p)*t;
  }
  void Air(double el,double[] c){
    if(el>=0){ for(int i=0;i<3;i++) c[i]=Curve(el,Hor[i],Mid[i],Top[i]); }
    else { double k=Smooth(0,90,-el); for(int i=0;i<3;i++) c[i]=Lerp(Hor[i],Low[i],k); }
  }

  // ---------------------------------------------------------------- building clouds
  static void Dir(double az,double el,double[] d){ double a=az*D2R,e=el*D2R; d[0]=Math.Sin(a)*Math.Cos(e); d[1]=Math.Sin(e); d[2]=-Math.Cos(a)*Math.Cos(e); }
  static void Place(Thing t,double az,double el){ double a=az*D2R,e=el*D2R; t.F=new double[3]; Dir(az,el,t.F);
    t.R=new double[]{Math.Cos(a),0,Math.Sin(a)}; t.U=new double[]{-Math.Sin(a)*Math.Sin(e),Math.Cos(e),Math.Cos(a)*Math.Sin(e)}; }

  static double TopAt(Mound m,double x){ double t=m.Base; foreach(double[] p in m.P){ double q=(x-p[0])/p[2]; if(q>-1&&q<1) t=Math.Max(t,p[1]+p[3]*Math.Sqrt(1-q*q)); } return t; }

  // a heap: one big crown puff, smaller puffs walking down both sides, a flat base
  void Heap(Cloud c,Rng g,double cx,double hw,double H,double bas){
    Mound m=new Mound(); double size=c.Size; m.Base=bas; m.K=size*0.10; c.M.Add(m);
    double low=Clamp(1.35-H/(size*4.2),0,1);   // low heaps get relatively bigger puffs
    double R=Math.Min(H*(g.R(0.30,0.36)+0.16*low),hw*0.46); double x0=cx+g.R(-0.28,0.28)*hw, y0=H-R;
    m.P.Add(new double[]{x0,y0,R*g.R(1.0,1.08),R,R});
    // one low shoulder, so a big crown never looks like a ball
    if(R>size*1.2){ double a=g.R(60,84)*D2R*(g.N()<0.5?-1:1), r=R*g.R(0.50,0.66); m.P.Add(new double[]{x0+Math.Sin(a)*R*0.78,y0+Math.Cos(a)*R*0.78,r*1.05,r,r}); }
    double[] ends=new double[2], es=new double[2];
    for(int side=0;side<2;side++){ double sg=side==0?-1:1; double re=Clamp(H*(g.R(0.17,0.24)+0.08*low),size*0.5,size*1.0), ye=re*0.74+bas, ex=cx+sg*(hw-re), run=(ex-x0)*sg;
      double e1=g.R(0.85,1.2), e2=g.R(0.95,1.5);   // slope of this side
      double px=x0,py=y0,pr=R,a=0; bool big=g.N()<0.4;
      for(int n=0;n<14;n++){ double q0=(px-x0)*sg/run; double r=Lerp(R*0.92,re,Math.Pow(Clamp(q0,0,1),0.8))*(big?g.R(1.0,1.18):g.R(0.60,0.78)); r=Math.Max(r,re*0.85); big=!big;
        double want=(pr+r)*g.R(0.72,0.84), x=px,y=py; bool ok=false;
        for(;a<Math.PI/2;a+=0.004){ x=x0+sg*run*Math.Pow(Math.Sin(a),e1); y=ye+(y0-ye)*Math.Pow(Math.Cos(a),e2)+(R-r)*0.35*Math.Cos(a); if(y<bas+r*0.62) y=bas+r*0.62; if((x-px)*(x-px)+(y-py)*(y-py)>=want*want){ ok=true; break; } }
        if(!ok||Math.Sqrt((ex-x)*(ex-x)+(ye-y)*(ye-y))<(r+re)*0.42) break;
        m.P.Add(new double[]{x,y,r*g.R(1.0,1.08),r,Math.Min(r,y-bas)});
        // now and then a small puff in the notch
        if(g.N()<0.2){ double dx=x-px,dy=y-py,dl=Math.Sqrt(dx*dx+dy*dy)*sg, rr=Math.Min(pr,r)*g.R(0.42,0.55), up=Math.Min(pr,r)*0.6; m.P.Add(new double[]{(px+x)/2-dy/dl*up,(py+y)/2+dx/dl*up,rr,rr,rr}); }
        px=x; py=y; pr=r; }
      double far=Math.Sqrt((ex-px)*(ex-px)+(ye-py)*(ye-py));
      if(far>(pr+re)*0.80){ double r=Math.Max(re,Math.Min(pr*0.9,far*0.45)), x=(px*re+ex*pr)/(pr+re), y=Math.Max(bas+r*0.62,(py*re+ye*pr)/(pr+re)); m.P.Add(new double[]{x,y,r,r,Math.Min(r,y-bas)}); }
      m.P.Add(new double[]{ex,ye,re*1.12,re,ye-bas}); ends[side]=ex; es[side]=re;
    }
    m.L=ends[0]; m.R=ends[1];
    // body under the puffs, and a smoothed height for the colour edges (low at steep ends)
    int N=64; m.Fill=new double[N+1]; double[] top=new double[N+1], lo=new double[N+1], st=new double[N+1]; int er=Math.Max(2,(int)(size*0.75/(m.R-m.L)*N));
    for(int i=0;i<=N;i++){ double x=Lerp(m.L,m.R,i/(double)N); top[i]=TopAt(m,x)-bas; m.Fill[i]=bas+top[i]*0.72; }
    for(int i=0;i<=N;i++){ double a=1e9; for(int j=-er;j<=er;j++){ int k=i+j; a=Math.Min(a,k<0||k>N?(k<0?top[0]:top[N])*0.9:top[k]); } lo[i]=a; }
    for(int i=0;i<=N;i++){ double a=0,w=0; for(int j=-5;j<=5;j++){ int k=i+j; if(k<0||k>N) continue; a+=lo[k]; w++; } st[i]=a/w; }
    // colour edges, both made of hanging circles. The light side keeps more white
    double lit=c.Side>0?1:-1, xl=m.L-es[0], xr=m.R+es[1];
    for(int k=0;k<2;k++){ List<double[]> E=k==0?m.W:m.B; double x=xl+es[0]*(lit<0?0.35:0.6), stop=xr-es[1]*(lit>0?0.35:0.6), pr=0, f=g.R(0.36,0.46); bool big=g.N()<0.5;
      for(int n=0;n<40;n++){ double t=st[(int)Clamp((x-m.L)/(m.R-m.L)*N,0,N)], soft=Math.Min(t,H*0.62)*0.6+t*0.4;
        double r=k==0?Clamp(soft*(big?g.R(0.40,0.56):g.R(0.22,0.32)),size*0.32,size*1.5):size*(big?g.R(1.0,1.5):g.R(0.6,0.9)); big=!big;
        if(n>0) x+=(pr+r)*(k==0?g.R(0.70,0.86):g.R(0.62,0.8));
        if(x>stop){ if(x-r*0.7>stop) break; x=stop; }
        t=st[(int)Clamp((x-m.L)/(m.R-m.L)*N,0,N)]; soft=Math.Min(t,H*0.62)*0.6+t*0.4;
        double tilt=1-0.2*lit*Clamp((x-cx)/hw,-1,1);
        double yb=k==0?soft*f*tilt*g.R(0.82,1.2):Math.Min(size*g.R(0.20,0.34),t*0.3)*tilt;
        E.Add(new double[]{x,bas+yb+r,r}); pr=r; if(x>=stop) break; }
    }
    m.X0=1e9; m.X1=-1e9; m.Y1=-1e9; double mg=m.K+0.1; m.Y0=bas-mg-size*0.3;
    foreach(double[] p in m.P){ m.X0=Math.Min(m.X0,p[0]-p[2]-mg); m.X1=Math.Max(m.X1,p[0]+p[2]+mg); m.Y1=Math.Max(m.Y1,p[1]+p[3]+mg); }
  }

  // heaps: triples of centre x, half width, height in degrees, from back to front
  void Make(bool bank,double az,double el,double size,int seed,double haze,double[] h){
    Cloud c=new Cloud(); c.Bank=bank; c.Az=az; c.El=el; c.Size=size; c.Haze=haze; Place(c,az,el);
    double s=Math.Sin((SunAz-az)*D2R); c.Side=Math.Abs(s)<0.35?(s<0?-0.35:0.35):s;   // + = light from the right
    c.Sx=-0.20*size*c.Side; c.Sy=0.26*size;                                          // shadow of a front heap on the one behind it
    Rng g=new Rng(seed);
    for(int i=0;i<h.Length;i+=3) Heap(c,g,h[i],h[i+1],h[i+2],-0.05*size*(i/3));
    foreach(Mound m in c.M){ c.X0=Math.Min(c.X0,m.X0); c.X1=Math.Max(c.X1,m.X1); c.Y0=Math.Min(c.Y0,m.Y0); c.Y1=Math.Max(c.Y1,m.Y1); }
    double w=Math.Max(Math.Abs(c.X0),Math.Abs(c.X1)), v=Math.Max(Math.Abs(c.Y0),Math.Abs(c.Y1)); c.Reach=Math.Sqrt(w*w+v*v)+1; C.Add(c);
  }
  // az = compass direction, el = height of the flat base, size = puff size, seed = shape
  void Bank(double az,double el,double size,int seed,double haze,params double[] h){ Make(true,az,el,size,seed,haze,h); }   // bends round the horizon
  void Puff(double az,double el,double size,int seed,params double[] h){ Make(false,az,el,size,seed,0,h); }                  // free cloud, straight base

  // turns the last cloud a little, + = right side up
  void Tilt(double deg){ Cloud c=C[C.Count-1]; double a=deg*D2R; double[] r=new double[3], u=new double[3]; for(int i=0;i<3;i++){ r[i]=c.R[i]*Math.Cos(a)+c.U[i]*Math.Sin(a); u[i]=c.U[i]*Math.Cos(a)-c.R[i]*Math.Sin(a); } c.R=r; c.U=u; }

  // ---------------------------------------------------------------- reading clouds
  // distance to the outline of a heap, negative inside
  static double Sil(Mound m,double x,double y){
    if(x<m.X0||x>m.X1||y<m.Y0||y>m.Y1) return 1;
    double u=Clamp((x-m.L)/(m.R-m.L),0,1)*(m.Fill.Length-1); int i0=Math.Min(m.Fill.Length-2,(int)u); double top=Lerp(m.Fill[i0],m.Fill[i0+1],u-i0);
    double sd=Math.Max(Math.Max(m.L-x,x-m.R),Math.Max((y-top)*0.8,m.Base-y));
    for(int i=0;i<m.P.Count;i++){ double[] p=m.P[i]; double dx=x-p[0], dy=y-p[1], ry=dy>=0?p[3]:p[4]; double ex=dx/p[2], ey=dy/ry, q=ex*ex+ey*ey; if(q>9) continue; q=Math.Sqrt(q);
      double gx=ex/p[2], gy=ey/ry, gl=Math.Sqrt(gx*gx+gy*gy)+1e-9; double d=q<0.3?-0.7*Math.Min(p[2],ry):(q-1)*q/gl;
      double h=Clamp(0.5+0.5*(sd-d)/m.K,0,1); sd=sd+(d-sd)*h-m.K*h*(1-h); }   // soft join, rounds the notches a little
    return sd;
  }
  static bool Above(List<double[]> e,double x,double y){ int n=e.Count-1; for(int i=0;i<=n;i++){ double[] p=e[i]; double dx=x-p[0], dy=y-p[1]; if((dx>p[2]&&i<n)||(dx<-p[2]&&i>0)) continue; if(dy>0||dx*dx+dy*dy<p[2]*p[2]) return true; } return false; }

  // -1 = no cloud here, else tone 0, 1 or 2
  static int Eval(Cloud c,double x,double y){
    if(x<=c.X0||x>=c.X1||y<=c.Y0||y>=c.Y1) return -1;
    for(int i=c.M.Count-1;i>=0;i--){ Mound m=c.M[i]; if(Sil(m,x,y)>=0) continue;
      int t=Above(m.W,x,y)?0:2; for(int j=0;j<c.M.Count&&t==2;j++) if(Above(c.M[j].B,x,y)) t=1;   // the dark base runs through all heaps
      for(int j=i+1;j<c.M.Count&&t<1;j++) if(Sil(c.M[j],x-c.Sx,y-c.Sy)<0) t=1;
      return t; }
    return -1;
  }
  static double Depth(Cloud c,double x,double y){ double d=0; foreach(Mound m in c.M) d=Math.Max(d,-Sil(m,x,y)); return d; }   // how far inside the outline

  static bool Local(Thing k,double dx,double dy,double dz,out double x,out double y){ x=y=0; double f=dx*k.F[0]+dy*k.F[1]+dz*k.F[2]; if(f<0.3) return false; x=(dx*k.R[0]+dy*k.R[1]+dz*k.R[2])/f*R2D; y=(dx*k.U[0]+dy*k.U[1]+dz*k.U[2])/f*R2D; return true; }
  static bool Local(Cloud c,double dx,double dy,double dz,double el,out double x,out double y){
    if(!c.Bank) return Local((Thing)c,dx,dy,dz,out x,out y);
    x=Math.Atan2(dx,-dz)*R2D-c.Az; while(x>180) x-=360; while(x<-180) x+=360; y=el-c.El; return true; }

  // ---------------------------------------------------------------- stars
  static double StarAt(Star s,double x,double y){
    double d=Math.Sqrt(x*x+y*y); if(!s.Spark) return d<s.S/2?s.A:0;
    double R=s.S/2, a=Math.Abs(x)*1.12, b=Math.Abs(y), sd;                       // four points, sides are quarter circles, round tips
    if(a>R) sd=Math.Sqrt((a-R)*(a-R)+b*b); else if(b>R) sd=Math.Sqrt((b-R)*(b-R)+a*a); else sd=R-Math.Sqrt((R-a)*(R-a)+(R-b)*(R-b));
    if(sd<R*0.07) return s.A; double g=Clamp(1-d/(R*1.25),0,1); return 0.30*g*g;
  }
  void Stars(int seed,int sparks,int dots){
    Rng g=new Rng(seed); int made=0; double[] d=new double[3];
    for(int tries=0;tries<400000&&made<sparks+dots;tries++){ bool sp=made<sparks; int i=sp?made:made-sparks;
      double el=Math.Asin(g.N())*R2D, az=g.N()*360, size=sp?(i<4?3.5:(i<12?2.6:1.9)):(i<30?0.74:(i<100?0.55:0.40));
      if(el-size/2<6.5) continue;
      double p=0.22+0.78*Math.Pow((el-6)/84,0.9); p*=0.72+0.28*Math.Sin(az*3*D2R+1.1)*Math.Sin(el*0.13+az*0.021);   // denser near the top, a little patchy
      if(g.N()>p) continue;
      Star s=new Star(); Place(s,az,el); s.Spark=sp; s.S=size; s.A=sp?1:(i<30?1.0:(i<100?0.92:0.80)); s.Reach=size;
      double w=g.N(); s.Col=sp?new double[]{255,249,218}:new double[]{Lerp(255,250,w),Lerp(244,250,w),Lerp(202,232,w)};
      bool free=true;
      foreach(Star o in S){ double a=Math.Acos(Clamp(s.F[0]*o.F[0]+s.F[1]*o.F[1]+s.F[2]*o.F[2],-1,1))*R2D; if(a<(sp&&o.Spark?11+size:(s.S+o.S)/2+1.7)){ free=false; break; } }
      for(int k=0;k<17&&free;k++){ double q=k==0?0:size/2+1.5, x=q*Math.Cos(k*Math.PI/8), y=q*Math.Sin(k*Math.PI/8);   // never on or right next to a cloud
        for(int j=0;j<3;j++) d[j]=s.F[j]+(s.R[j]*x+s.U[j]*y)*D2R; double l=Math.Sqrt(d[0]*d[0]+d[1]*d[1]+d[2]*d[2]), cx, cy;
        foreach(Cloud c in C) if(Local(c,d[0],d[1],d[2],Math.Asin(d[1]/l)*R2D,out cx,out cy)&&Eval(c,cx,cy)>=0){ free=false; break; } }
      if(free){ S.Add(s); made++; } }
  }

  // ---------------------------------------------------------------- the one function that everything is drawn with
  public void Colour(double dx,double dy,double dz,double[] o,double[] t){
    double l=1/Math.Sqrt(dx*dx+dy*dy+dz*dz); dx*=l; dy*=l; dz*=l;
    double el=Math.Asin(Clamp(dy,-1,1))*R2D, x, y; Air(el,o);
    int[] cell=Cell(dx,dy,dz); if(cell==null) return;
    for(int i=0;i<cell.Length;i++){
      if(cell[i]>=C.Count){ Star s=S[cell[i]-C.Count]; if(!Local(s,dx,dy,dz,out x,out y)) continue; double a=StarAt(s,x,y); if(a>0) for(int j=0;j<3;j++) o[j]=Lerp(o[j],s.Col[j],a); continue; }
      Cloud c=C[cell[i]]; if(!Local(c,dx,dy,dz,el,out x,out y)) continue;
      int k=Eval(c,x,y); if(k<0) continue; Air(el,t); for(int j=0;j<3;j++) o[j]=Lerp(Tone[k][j],t[j],c.Haze);
      if(Rim!=null){ double w=(1-Smooth(4,16,el))*(1-Smooth(0.04,0.36,Depth(c,x,y)))*0.42; for(int j=0;j<3;j++) o[j]=Lerp(o[j],Rim[j],w); }
    }
  }

  // small boxes in space that know which clouds and stars touch them
  int[] Cell(double x,double y,double z){ int a=(int)((x+1)*0.5*GN), b=(int)((y+1)*0.5*GN), c=(int)((z+1)*0.5*GN); if(a>=GN)a=GN-1; if(b>=GN)b=GN-1; if(c>=GN)c=GN-1; return grid[(a*GN+b)*GN+c]; }
  void Finish(){
    grid=new int[GN*GN*GN][]; double h=1.0/GN, half=Math.Sqrt(3)*h; List<Thing> all=new List<Thing>(); foreach(Cloud c in C) all.Add(c); foreach(Star s in S) all.Add(s);
    for(int a=0;a<GN;a++) for(int b=0;b<GN;b++) for(int c=0;c<GN;c++){ double x=(a+0.5)*2*h-1, y=(b+0.5)*2*h-1, z=(c+0.5)*2*h-1, l=Math.Sqrt(x*x+y*y+z*z); if(l<1-half-0.01||l>1+half+0.01) continue;
      x/=l; y/=l; z/=l; List<int> t=null;
      for(int i=0;i<all.Count;i++){ Thing k=all[i]; double dot=Clamp(x*k.F[0]+y*k.F[1]+z*k.F[2],-1,1); if(Math.Acos(dot)*R2D<k.Reach+half*R2D*1.1+0.3){ if(t==null) t=new List<int>(); t.Add(i); } }
      if(t!=null) grid[(a*GN+b)*GN+c]=t.ToArray(); }
  }

  // ---------------------------------------------------------------- compositions
  public void Day(){
    // far away and hazy
    Bank(-39,1.15,2.2,62,0.5, 0,9,5, -7,6,3.5);
    Bank(-86,1.15,2.2,61,0.5, -2,8,5.5, 6,6,4);
    Bank(65,1.15,2.2,64,0.5, 0,7,4.6);
    Bank(103,1.15,2.2,65,0.5, 0,9,5.5);
    Bank(145,1.15,2.4,66,0.5, 3,9,6.2, -6,7,4.5);
    Bank(218,1.15,2.2,68,0.5, 0,9,7, 9,7,4.4);
    // near banks, with open gaps between them
    Bank(13,0.7,1.6,13,0, 0,5.5,4.2);
    Bank(45,1.1,2.5,14,0, 6,8.5,12, -6,8,9.5, 13,5.5,6, 1,8,5);
    Bank(84,0.9,2.1,15,0, -1,8,6.6, -8,6,4.6, 7,7,4.8);
    Bank(160,0.7,1.8,17,0, 0,6.5,5.4, 4,4.5,3.4);
    Bank(119,1.1,2.7,16,0, 6,9.5,12.6, -4,9,8.6, -13,6,5.6, 14,6,7, 3,8,5);
    Bank(233,0.9,2.1,19,0, -1,7.5,7.2, 5,4.5,4);
    Bank(196,1.1,2.5,18,0, -8,9,10.8, 9,8.5,9.4, 0,8,7, -15,5.5,5.2, 15,5.5,4.6);
    Bank(259,1.0,2.5,20,0, 1,7.5,12.4, -5,6,7, 6,5.5,5.4);
    Bank(-17,0.8,2.0,12,0, -4,7,7, 6,6,5, -1,6,3.4);
    Bank(-61,1.1,2.6,11,0, -4,8.5,12.6, 6,9,9, -12,6,7, 13,5.5,5.5, 1,8,5.2);
    // middle clouds. North (the clock tower) stays clean
    Puff(39,17,1.8,31, 4.5,6.8,6.4, -4.5,6.5,3.9); Tilt(-5);
    Puff(62,34,1.3,32, 0,4.4,3.8, 3,3,2.2);
    Puff(90,23,2.2,33, -1,7.5,9, 7,6,5.4, -8,5.5,4.4, 2,6,3.6);
    Puff(116,35,1.5,34, -3.5,5,4.4, 4.5,5.5,3);
    Puff(140,20,1.8,35, -3,5.5,6.2, 4,5,3.8);
    Puff(168,31,2.1,36, -6,7,6.6, 7,6.5,8, 0,7,4, 14,4,3);
    Puff(199,19,1.5,37, 0,5,4.2, 4,3.5,2.6);
    Puff(214,36,1.3,38, 0,3.8,3.4, -3,2.6,2);
    Puff(232,24,2.3,39, 5,7.5,9.6, -5,7,6, -12,4,3, 11,4.5,4, 0,6,3.6);
    Puff(268,29,1.7,40, -1,6,5.6, 5,4.5,3.4);
    Puff(297,34,1.7,41, 4,6,5, -5,6.5,3.6);
    Puff(320,20,1.7,42, -3,6,6.4, 5,5.5,3.8); Tilt(5);
    // small wisps higher up
    Puff(12,57,0.9,51, 0,4.2,1.9, 3.4,3,1.2);
    Puff(72,60,0.8,52, 0.5,3.2,1.7, -2.4,2.4,1.1);
    Puff(146,55,0.9,53, -1,4,2.0, 3,3.4,1.3, -4.4,1.8,1.0);
    Puff(196,63,0.8,54, 0,3.4,1.6);
    Puff(252,53,0.9,55, 1.5,3.8,2.1, -2.6,3.4,1.3);
    Puff(318,62,0.8,56, -0.6,3.0,1.7, 2.4,2.4,1.0);
    Finish();
  }

  public void Night(){
    Top=new double[]{10,24,70}; Mid=new double[]{18,52,112}; Hor=new double[]{44,132,150}; Low=new double[]{30,98,134};
    Tone=new double[][]{ new double[]{58,92,158}, new double[]{40,66,128}, new double[]{30,50,104} }; Rim=new double[]{120,204,206}; SunAz=135;
    // far away and hazy
    Bank(-52,1.15,2.2,161,0.45, 0,9,6, 7,6,4);
    Bank(72,1.15,2.2,162,0.45, 0,10,5.4, -7,6,3.8);
    Bank(158,1.15,2.2,163,0.45, 0,9,6.5);
    Bank(232,1.15,2.2,164,0.45, 0,10,5, 8,6,3.6);
    // near banks
    Bank(-24,0.9,2.1,111,0, 0,8,6.4, 7,6,4.6);
    Bank(33,1.0,2.4,112,0, 4,9,9.6, -6,7,6, 11,6,5);
    Bank(98,1.1,2.7,113,0, -5,9,12.4, 6,9,8.4, 14,6,5.4, -1,8,5);
    Bank(137,0.8,1.9,114,0, 0,6.5,5.6);
    Bank(182,1.1,2.6,115,0, 5,9,11.4, -7,8,8, -14,5.5,4.8, 0,8,4.8);
    Bank(-108,1.1,2.6,116,0, -6,8.5,9, 5,8.5,12.6, 13,6,6.4, -1,7,5);
    Bank(-74,0.8,1.9,117,0, 0,6,5);
    // middle clouds
    Puff(46,22,1.7,131, -2,6,5.8, 5,5,3.6); Tilt(-5);
    Puff(84,31,1.9,132, 3,6.5,6.8, -5,6,4.2);
    Puff(128,21,1.6,133, 0,6,5, 5,4,3);
    Puff(206,27,2.1,134, -3,7,7.4, 6,6,5, 1,6,3.4);
    Puff(262,33,1.6,135, 2,5.5,5, -4,5,3.4);
    Puff(312,20,1.8,136, 3,6,6.4, -5,5.5,4); Tilt(5);
    // small wisps higher up
    Puff(24,55,0.8,151, 0,3.6,1.7, 2.8,2.6,1.1);
    Puff(166,52,0.9,152, 0,4,1.9, -3,3,1.2);
    Puff(286,58,0.8,153, 0.6,3.4,1.7);
    Stars(7,26,220); Finish();
  }

  // ---------------------------------------------------------------- pictures
  // very light dither, hides the steps of 8-bit colour. Flat cloud tones stay flat
  static byte Dith(double v,int x,int y,int ch){ double q=0.06711056*(x+ch*5.588238)+0.00583715*(y+ch*11.1); q=52.9829189*(q-Math.Floor(q)); q-=Math.Floor(q); int r=(int)Math.Floor(v+q); return (byte)(r<0?0:(r>255?255:r)); }
  static void Save(byte[] d,int w,int h,string f){
    using(Bitmap b=new Bitmap(w,h,PixelFormat.Format24bppRgb)){ BitmapData bd=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format24bppRgb);
      for(int y=0;y<h;y++) Marshal.Copy(d,y*w*3,new IntPtr(bd.Scan0.ToInt64()+(long)y*bd.Stride),w*3); b.UnlockBits(bd); b.Save(f,ImageFormat.Png); } }
  static byte[] Load(string f,out int w){
    using(Bitmap b=new Bitmap(f)){ w=b.Width; int h=b.Height; byte[] d=new byte[w*h*3]; BitmapData bd=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format24bppRgb);
      for(int y=0;y<h;y++) Marshal.Copy(new IntPtr(bd.Scan0.ToInt64()+(long)y*bd.Stride),d,y*w*3,w*3); b.UnlockBits(bd); return d; } }
  static byte[] Turn(byte[] a,int S,int deg){ int n=((deg/90)%4+4)%4; for(;n>0;n--){ byte[] b=new byte[a.Length]; for(int y=0;y<S;y++) for(int x=0;x<S;x++) for(int m=0;m<3;m++) b[(x*S+S-1-y)*3+m]=a[(y*S+x)*3+m]; a=b; } return a; }   // clockwise

  static readonly string[] Names={"Ft","Bk","Lf","Rt","Up","Dn"};
  // s = right, t = up, both -1 to 1
  static void FaceDir(int f,double s,double t,double[] d){
    switch(f){ case 0: d[0]=s; d[1]=t; d[2]=-1; break; case 1: d[0]=-s; d[1]=t; d[2]=1; break; case 2: d[0]=-1; d[1]=t; d[2]=-s; break;
      case 3: d[0]=1; d[1]=t; d[2]=s; break; case 4: d[0]=s; d[1]=1; d[2]=t; break; default: d[0]=s; d[1]=-1; d[2]=-t; break; } }
  static int FaceOf(double x,double y,double z,out double s,out double t){
    double ax=Math.Abs(x), ay=Math.Abs(y), az=Math.Abs(z);
    if(ay>=ax&&ay>=az){ s=x/ay; if(y>0){ t=z/ay; return 4; } t=-z/ay; return 5; }
    if(az>=ax){ t=y/az; if(z<0){ s=x/az; return 0; } s=-x/az; return 1; }
    t=y/ax; if(x>0){ s=z/ax; return 3; } s=-z/ax; return 2; }

  const int NS=21;   // samples per pixel on clouds and stars, spread so that every edge gets clean steps
  static double Ox(int i){ return (i+0.5)/NS; } static double Oy(int i){ return ((i*8)%NS+0.5)/NS; }

  public void Faces(int size,string prefix,int turnUp,int turnDn){
    for(int f=0;f<6;f++){ int face=f; byte[] o=new byte[size*size*3];
      Parallel.For(0,size,PO,delegate(int y){ double[] c=new double[3],t=new double[3],s=new double[3],d=new double[3];
        for(int x=0;x<size;x++){ FaceDir(face,(x+0.5)/size*2-1,1-(y+0.5)/size*2,d); double l=1/Math.Sqrt(d[0]*d[0]+d[1]*d[1]+d[2]*d[2]);
          if(Cell(d[0]*l,d[1]*l,d[2]*l)==null) Colour(d[0],d[1],d[2],s,t);
          else { s[0]=s[1]=s[2]=0; for(int i=0;i<NS;i++){ FaceDir(face,(x+Ox(i))/size*2-1,1-(y+Oy(i))/size*2,d); Colour(d[0],d[1],d[2],c,t); s[0]+=c[0]; s[1]+=c[1]; s[2]+=c[2]; } s[0]/=NS; s[1]/=NS; s[2]/=NS; }
          int q=(y*size+x)*3; for(int m=0;m<3;m++) o[q+2-m]=Dith(s[m]+1e-6,x,y,m); } });
      if(f==4) o=Turn(o,size,turnUp); if(f==5) o=Turn(o,size,turnDn);
      Save(o,size,size,prefix+"_"+Names[f]+".png"); }
  }

  // ---------------------------------------------------------------- sun and moon, transparent background
  delegate void Painter(double x,double y,double[] c);   // x, y in pixels from the middle, y up. c = r, g, b, alpha 0..1
  static void Sprite(int size,double[] glow,Painter paint,string f){
    byte[] o=new byte[size*size*4]; double k=512.0/size;
    Parallel.For(0,size,PO,delegate(int y){ double[] c=new double[4],s=new double[4];
      for(int x=0;x<size;x++){ s[0]=s[1]=s[2]=s[3]=0; for(int i=0;i<NS;i++){ paint(((x+Ox(i))-size/2.0)*k,(size/2.0-(y+Oy(i)))*k,c); for(int m=0;m<3;m++) s[m]+=c[m]*c[3]; s[3]+=c[3]; }
        double a=s[3]/NS; int q=(y*size+x)*4; for(int m=0;m<3;m++) o[q+2-m]=(byte)Clamp(Math.Round(s[3]>1e-6?s[m]/s[3]:glow[m]),0,255); o[q+3]=Dith(a*255,x,y,0); } });
    using(Bitmap b=new Bitmap(size,size,PixelFormat.Format32bppArgb)){ BitmapData bd=b.LockBits(new Rectangle(0,0,size,size),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(o,0,bd.Scan0,o.Length); b.UnlockBits(bd); b.Save(f,ImageFormat.Png); }
  }
  static void Set(double[] c,double r,double g,double b,double a){ c[0]=r; c[1]=g; c[2]=b; c[3]=a; }

  public static void Sun(string f){ double[] glow={255,232,140};
    Sprite(512,glow,delegate(double x,double y,double[] c){ double d=Math.Sqrt(x*x+y*y), R=138;
      if(d<R){ double k=Smooth(0.25,1.05,d/R); Set(c,255,Lerp(253,214,k),Lerp(236,84,k),1); return; }
      double q=Clamp(1-(d-R)/(250-R),0,1); Set(c,glow[0],glow[1],glow[2],0.66*q*q); },f); }

  public static void Moon(string f){ double[] glow={250,244,214};
    double[][] cr={ new double[]{-50,34,41}, new double[]{52,-34,31}, new double[]{40,72,20}, new double[]{-24,-78,22} };   // craters: x, y, radius
    Sprite(512,glow,delegate(double x,double y,double[] c){ double d=Math.Sqrt(x*x+y*y), R=150;
      if(d>=R){ double q=Clamp(1-(d-R)/(250-R),0,1); Set(c,glow[0],glow[1],glow[2],0.50*q*q); return; }
      Set(c,255,249,222,1);
      double e=Math.Sqrt((x+20)*(x+20)+(y-18)*(y-18)); if(e>R-6) Set(c,238,224,192,1); e=Math.Sqrt((x+9)*(x+9)+(y-8)*(y-8)); if(e>R-1) Set(c,220,204,180,1);   // shaded side, lower right
      foreach(double[] k in cr){ double kd=Math.Sqrt(k[0]*k[0]+k[1]*k[1]), ux=k[0]/kd, uy=k[1]/kd, sq=Math.Sqrt(1-kd*kd/(R*R))*0.35+0.65;   // craters get narrower near the edge
        double dx=x-k[0], dy=y-k[1], a=(dx*ux+dy*uy)/sq, b=-dx*uy+dy*ux, r=Math.Sqrt(a*a+b*b);
        double hx=dx-k[2]*0.13, hy=dy+k[2]*0.13, ha=(hx*ux+hy*uy)/sq, hb=-hx*uy+hy*ux;
        if(r>=k[2]){ if(Math.Sqrt(ha*ha+hb*hb)<k[2]) Set(c,255,254,240,1); continue; }
        if(Math.Sqrt(ha*ha+hb*hb)<k[2]*0.98) Set(c,234,217,180,1); else Set(c,214,195,160,1); }
    },f); }
  // ---------------------------------------------------------------- previews, read back from the finished PNG files
  static byte[][] img; static int isz;
  public static void Open(string prefix,int turnUp,int turnDn){ img=new byte[6][]; for(int f=0;f<6;f++) img[f]=Load(prefix+"_"+Names[f]+".png",out isz); img[4]=Turn(img[4],isz,360-turnUp); img[5]=Turn(img[5],isz,360-turnDn); }
  static void Tap(double x,double y,double z,double[] c){ double s,t; int f=FaceOf(x,y,z,out s,out t); byte[] a=img[f];
    double u=Clamp((s+1)/2*isz-0.5,0,isz-1), v=Clamp((1-t)/2*isz-0.5,0,isz-1); int x0=(int)u,y0=(int)v,x1=Math.Min(isz-1,x0+1),y1=Math.Min(isz-1,y0+1); u-=x0; v-=y0;
    for(int m=0;m<3;m++) c[2-m]=Lerp(Lerp(a[(y0*isz+x0)*3+m],a[(y0*isz+x1)*3+m],u),Lerp(a[(y1*isz+x0)*3+m],a[(y1*isz+x1)*3+m],u),v); }
  public static void Camera(double yaw,double pitch,double fov,int w,int h,string f){
    double a=yaw*D2R,p=pitch*D2R,k=Math.Tan(fov*D2R/2); byte[] o=new byte[w*h*3];
    double[] F={Math.Sin(a)*Math.Cos(p),Math.Sin(p),-Math.Cos(a)*Math.Cos(p)}, R={Math.Cos(a),0,Math.Sin(a)}, U={-Math.Sin(a)*Math.Sin(p),Math.Cos(p),Math.Cos(a)*Math.Sin(p)};
    Parallel.For(0,h,PO,delegate(int y){ double[] c=new double[3],s=new double[3];
      for(int x=0;x<w;x++){ s[0]=s[1]=s[2]=0; for(int i=0;i<4;i++){ double u=((x+0.25+0.5*(i&1))/w*2-1)*k*w/h, v=(1-(y+0.25+0.5*(i>>1))/h*2)*k;
          Tap(F[0]+R[0]*u+U[0]*v,F[1]+R[1]*u+U[1]*v,F[2]+R[2]*u+U[2]*v,c); s[0]+=c[0]; s[1]+=c[1]; s[2]+=c[2]; }
        int q=(y*w+x)*3; for(int m=0;m<3;m++) o[q+2-m]=(byte)Math.Round(s[m]/4); } });
    Save(o,w,h,f); }
  // Ft | Rt | Bk | Lf side by side
  public static void Strip(int cell,string f){ int[] ord={0,3,1,2}; byte[] o=new byte[cell*4*cell*3]; int n=Math.Max(1,isz/cell);
    for(int i=0;i<4;i++) for(int y=0;y<cell;y++) for(int x=0;x<cell;x++) for(int m=0;m<3;m++){ int a=0; for(int j=0;j<n;j++) for(int k=0;k<n;k++) a+=img[ord[i]][((y*isz/cell+j)*isz+x*isz/cell+k)*3+m]; o[(y*cell*4+i*cell+x)*3+m]=(byte)(a/(n*n)); }
    Save(o,cell*4,cell,f); }
  // compares the pixels on both sides of all 12 cube edges with ordinary neighbours inside a face
  public static string Seams(){ double[] d=new double[3], c=new double[3], e=new double[3]; double sum=0,ins=0; int n=0; double eps=1.0/isz;
    for(int f=0;f<6;f++) for(int side=0;side<4;side++) for(int i=0;i<isz;i++){ double q=(i+0.5)/isz*2-1; double s=side==0?-1+eps:(side==1?1-eps:q), t=side==2?-1+eps:(side==3?1-eps:q);
      FaceDir(f,s,t,d); Tap(d[0],d[1],d[2],c); double s2=side==0?-1-eps:(side==1?1+eps:s), t2=side==2?-1-eps:(side==3?1+eps:t); FaceDir(f,s2,t2,d); Tap(d[0],d[1],d[2],e);
      double s3=side==0?-1+3*eps:(side==1?1-3*eps:s), t3=side==2?-1+3*eps:(side==3?1-3*eps:t); double[] g=new double[3]; FaceDir(f,s3,t3,d); Tap(d[0],d[1],d[2],g);
      for(int m=0;m<3;m++){ sum+=Math.Abs(c[m]-e[m]); ins+=Math.Abs(c[m]-g[m]); n++; } }
    return string.Format("seams: average step across an edge {0:0.000}, average step inside a face {1:0.000} (of 255)",sum/n,ins/n); }

}
'@

[Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal'   # the PC stays usable while this paints
$cp = New-Object System.CodeDom.Compiler.CompilerParameters
$cp.GenerateInMemory = $true
$cp.CompilerOptions = '/optimize+'
$cp.ReferencedAssemblies.AddRange(@('System.dll','System.Core.dll','System.Drawing.dll'))
Add-Type -TypeDefinition $code -CompilerParameters $cp

$looks = if ($Look -eq 'All') { 'Day','Night' } else { $Look }
foreach ($l in $looks) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $s = New-Object SkyPainter
  if ($l -eq 'Day') { $s.Day() } else { $s.Night() }
  $n = $l.ToLower()
  "$l has $($s.C.Count) clouds and $($s.S.Count) stars"
  if ($l -eq 'Day') { [SkyPainter]::Sun("$PSScriptRoot\Sun.png") } else { [SkyPainter]::Moon("$PSScriptRoot\Moon.png") }
  $s.Faces($Size, "$PSScriptRoot\Sky_$l", $UpRotation, $DnRotation)
  "Sky_$l, 6 faces of $Size px, done in $([math]::Round($sw.Elapsed.TotalSeconds,1)) s"
  if ($Preview) {
    [SkyPainter]::Open("$PSScriptRoot\Sky_$l", $UpRotation, $DnRotation)
    [SkyPainter]::Camera(0, 10, 70, 960, 540, "$PSScriptRoot\preview_${n}_north.png")
    [SkyPainter]::Camera(90, 10, 70, 960, 540, "$PSScriptRoot\preview_${n}_east.png")
    [SkyPainter]::Camera(180, 10, 70, 960, 540, "$PSScriptRoot\preview_${n}_south.png")
    [SkyPainter]::Camera(270, 10, 70, 960, 540, "$PSScriptRoot\preview_${n}_west.png")
    [SkyPainter]::Camera(0, 60, 70, 960, 540, "$PSScriptRoot\preview_${n}_up.png")
    [SkyPainter]::Strip([math]::Min(512, $Size), "$PSScriptRoot\preview_${n}_strip.png")
    [SkyPainter]::Seams()
  }
}
