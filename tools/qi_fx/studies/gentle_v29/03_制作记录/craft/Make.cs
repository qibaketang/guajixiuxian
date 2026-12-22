global using V=System.Numerics.Vector3;
global using V4=System.Numerics.Vector4;
global using static System.MathF;
global using System.Drawing.Imaging;
global using System.Runtime.CompilerServices;
global using System.Runtime.InteropServices;
using System.Diagnostics;

partial class Bake {
 const int W=1024,H=640,N=W*H;

 const float X=522.5f,Y=406.8f,T=2*PI;
 static string src,dst;
 static Tex cloud,seal,nova;
 static readonly V Aqua=new(.065f,.83f,.76f),Ice=new(.38f,.88f,1),Waters=new(.04f,.53f,.72f),Gold=new(1,.49f,.085f),Amber=new(1,.66f,.19f),Pearl=new(1,.875f,.55f),Star=new(1,.96f,.81f);
 readonly V[] back=new V[N],front=new V[N];

 readonly float t,flow,close,impact,pulse,orb,cy;
 readonly int index;
 static float l(float a,float b,float u)=>a+(b-a)*u;
 static V mix(V a,V b,float u)=>a+(b-a)*u;
 static float sat(float x)=>Min(1,Max(0,x));
 static float smooth(float x)=>x*x*(3-2*x);
 static float sm(float a,float b,float x)=>smooth(sat((x-a)/(b-a)));
 static float sq(float a)=>a*a;
 static float fract(float a)=>a-Floor(a);
 static float rand(int i){uint x=(uint)i*2654435769U; x^=x>>16;x*=0x7feb352d;x^=x>>15;x*=0x846ca68b;x^=x>>16;return (x&65535)/65536f;}
 static float bell(float x){float u=Max(0,1-.175f*x*x);return sq(sq(u))*u*u;}
 static float[] sine=Enumerable.Range(0,32768).Select(i=>Sin(i*T/32768)).ToArray();
 [MethodImpl(MethodImplOptions.AggressiveInlining)]static float s(float a)=>sine[(int)(a*5215.189f)&32767];
 [MethodImpl(MethodImplOptions.AggressiveInlining)]static float c(float a)=>sine[((int)(a*5215.189f)+8192)&32767];
 static readonly float[] noiseMap=Enumerable.Range(0,256*256).Select(i=>rand(i)-.5f).ToArray();
 static float noise(float x,float y) {
  int i=(int)Floor(x),j=(int)Floor(y);
  float u=smooth(x-i),v=smooth(y-j);
  int a=i&255,b=(i+1)&255,d=(j&255)<<8,e=((j+1)&255)<<8;
  return l(l(noiseMap[d+a],noiseMap[d+b],u),l(noiseMap[e+a],noiseMap[e+b],u),v);
 }
 static float fog(float x,float y)=>noise(x,y)+.49f*noise(2.13f*x,2.13f*y)+.23f*noise(4.11f*x,4.11f*y)+.12f*noise(8.12f*x,8.12f*y);
 class Tex{
  int w,h; V4[] p;
  public unsafe Tex(string name){
   using var image=new Bitmap(Path.Combine(src,name+".png"));w=image.Width;h=image.Height;
   var map=image.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
   p=new V4[w*h];
   for(int y=0;y<h;y++){
    byte* j=(byte*)map.Scan0+y*map.Stride;
    for(int x=0;x<w;x++,j+=4)p[x+w*y]=new V4(j[2],j[1],j[0],j[3])/255;
   }
   image.UnlockBits(map);
  }
  public V4 get(float u,float v){
   if(u<=0||u>=1||v<=0||v>=1)return V4.Zero;
   u*=w-1;v*=h-1;int i=(int)u,j=(int)v,k=i+j*w;
   return V4.Lerp(V4.Lerp(p[k],p[k+1],u-i),V4.Lerp(p[k+w],p[k+w+1],u-i),v-j);
  }
 }
 Bake(int n){
  index=n;
  t=n/30f;
  impact=t-.8f;
  flow=sm(0,.28f,t)*sm(.82f,.62f,t);
  close=sm(.30f,.77f,t);
  pulse=bell(impact/.105f);
  orb=8+14*sm(.04f,.69f,t)+4*pulse;
  cy=Y-orb*.47f;
 }
 void Render(){
  Weave(); Heart(); Shock();
  Diffuse(front); Diffuse(back);
  SaveLayer(front,"front"); SaveLayer(back,"back");
 }
 static void Main(string[] args){
  var timer=Stopwatch.StartNew();
  dst=Path.GetFullPath(args[0]);src=Path.Combine(dst,"01_原画");
  cloud=new("silk");seal=new("heart");nova=new("pulse");
  foreach(string p in new[]{"front","back"})Directory.CreateDirectory(Path.Combine(dst,"02_序列帧",p));
  var ix=args.Skip(1).Select(int.Parse).ToArray();
  if(ix.Length==0)ix=Enumerable.Range(0,60).ToArray();
  if(ix.Any(n=>n<0||n>=60))throw new ArgumentException("Frames 0..59 only.");
  Parallel.ForEach(ix.Distinct(),new ParallelOptions{MaxDegreeOfParallelism=6},n=>new Bake(n).Render());
  Console.WriteLine("Finished "+ix.Length+" x 2 frames. "+timer.Elapsed);
 }
}
