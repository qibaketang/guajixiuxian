global using V=System.Numerics.Vector3;
global using V4=System.Numerics.Vector4;
global using static System.MathF;
global using System.Drawing.Imaging;
global using System.Runtime.CompilerServices;
global using System.Runtime.InteropServices;
using System.Diagnostics;

partial class Bake {
 const int W=1024,H=640,N=W*H;
 const int FW=1280,FH=800,F=FW*FH;
 const float X=522.5f,Y=406.8f,T=2*PI;
 static string src,stage,dst;
 static Tex cloud,seal,nova,avatar;
 static readonly V Aqua=new(.065f,.83f,.76f),Ice=new(.38f,.88f,1),Waters=new(.04f,.53f,.72f),Gold=new(1,.49f,.085f),Amber=new(1,.66f,.19f),Pearl=new(1,.875f,.55f),Star=new(1,.96f,.81f);
 static readonly V Vermilion=new(1,.068f,.014f),Cinnabar=new(.94f,.015f,.026f),Saffron=new(1,.36f,.028f);
 readonly V[] back=new V[N],front=new V[N];
 readonly V4[] face=new V4[N];
 readonly float t,charge,flow,spin,close,impact,reveal,vanish,hold,opening,pulse,orb,cy,vsize;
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
  index=n;t=n/30f;
  charge=sm(.15f,7.15f,t);spin=sm(2.1f,6.68f,t);close=sm(6.74f,8.18f,t);
  hold=sm(6.94f,8.16f,t);flow=sm(1.90f,4.54f,t)*sm(8.23f,7.98f,t);
  impact=t-8.4f;opening=sm(-.06f,.16f,impact);pulse=bell((impact-.076f)/.143f);
  reveal=sm(.33f,1.33f,impact);vanish=sm(3.53f,2.47f,impact);
  orb=(6.8f+18*charge+30*hold-5*sm(8.11f,8.37f,t))*(1-opening)+7*opening;
  cy=Y-orb*.62f;
  vsize=(.49f+.51f*spin)*(1-.966f*close);
 }
 void render(){
  Air(); Weave(); Sparks(); Heart(); Shock(); Spirit(); Diffuse(front);Diffuse(back);
  SaveLayer(front,"front");SaveLayer(back,"back");
 }
 static void Main(string[] a){
  var timer=Stopwatch.StartNew();
  dst=Path.GetFullPath(a[0]);src=Path.Combine(dst,"01_原画");stage=Path.GetFullPath(a[1]);
  cloud=new("silk");seal=new("heart");nova=new("pulse");avatar=new("spirit");
  foreach(string p in new[]{"front","back"})Directory.CreateDirectory(Path.Combine(dst,"02_序列帧",p));
  var ix=a.Skip(3).Select(int.Parse).ToArray();
  bool samples=ix.Length!=0;
  if(!samples)ix=Enumerable.Range(0,360).ToArray();
  int count=0;
  if(a[2]!="preview"){
   Parallel.ForEach(ix,new ParallelOptions{MaxDegreeOfParallelism=9},n=>{
    var b=new Bake(n);b.render();
    int z=Interlocked.Increment(ref count);if(z%30==0)Console.WriteLine("Baked "+z+" in "+timer.Elapsed.TotalSeconds.ToString("N1"));
   });
  }
  Console.WriteLine("Checking decoded layers");
  if(a[2]!="bake")Preview(ix,samples);
  Console.WriteLine("FINISHED "+ix.Length+" x 2 frames. "+timer.Elapsed);
 }
}
