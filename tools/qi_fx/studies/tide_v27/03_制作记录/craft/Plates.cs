partial class Bake{
 static string framePath(string layer,int n)=>Path.Combine(dst,"02_序列帧",layer,n.ToString("D4")+".png");
 [MethodImpl(MethodImplOptions.AggressiveInlining)]static byte u8(float a)=>(byte)(sat(a)*255+.50f);
 static float[] curve=Enumerable.Range(0,65536).Select(n=>1-Exp(-n*.000305f)).ToArray();
 static float energy(float n)=>curve[Math.Min(65535,(int)(Max(0,n)*4096))];
 unsafe void SaveLayer(V[] data,string layer){
  using var bitmap=new Bitmap(W,H,PixelFormat.Format32bppArgb);
  var bm=bitmap.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);
  for(int y=0,k=0;y<H;y++){
   byte* p=(byte*)bm.Scan0+bm.Stride*y;
   float border=sm(0,34,y)*sm(H-1,H-43,y);
   for(int x=0;x<W;x++,p+=4,k++){
    float bounds=border*sm(0,49,x)*sm(W-1,W-49,x);
    var d=data[k];
    var light=new V(energy(d.X),energy(d.Y),energy(d.Z));
    float alpha=Max(light.X,Max(light.Y,light.Z));
    byte b=u8(alpha*bounds);
    if(b<2){*(uint*)p=0;continue;}
    V rgb=light/alpha;
    p[0]=u8(rgb.Z);p[1]=u8(rgb.Y);p[2]=u8(rgb.X);p[3]=b;
   }
  }
  bitmap.UnlockBits(bm);
  bitmap.Save(framePath(layer,index),ImageFormat.Png);
 }
 static unsafe V4[] Decode(int n,string layer){
  using var bmp=new Bitmap(framePath(layer,n));
  if(bmp.Width!=W||bmp.Height!=H||bmp.PixelFormat!=PixelFormat.Format32bppArgb)throw new System.Exception("Invalid frame");
  var bm=bmp.LockBits(new Rectangle(0,0,W,H),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
  var pix=new V4[N];int filled=0;
  for(int y=0,k=0;y<H;y++){
   byte* p=(byte*)bm.Scan0+bm.Stride*y;
   for(int x=0;x<W;x++,k++,p+=4){
    float a=p[3]/255f;
    if(a<=0)continue;
    if(x==0||y==0||x==W-1||y==H-1)throw new Exception("Edge bleed");
    pix[k]=new V4(p[2]/255f,p[1]/255f,p[0]/255f,1)*a;filled++;
   }
  }
  if(filled<120)throw new Exception("Unexpected empty frame "+n+" "+layer);
  bmp.UnlockBits(bm);return pix;
 }
 static V4 sample(V4[] b,float x,float y){
  int i=(int)x,j=(int)y,k=i+j*W;
  if(i<0||i>=W-1||j<0||j>=H-1)return V4.Zero;
  return V4.Lerp(V4.Lerp(b[k],b[k+1],x-i),V4.Lerp(b[k+W],b[k+W+1],x-i),y-j);
 }
 static V over(V c,V4 fx,float visibility=1)=>c*(1-fx.W*visibility)+new V(fx.X,fx.Y,fx.Z)*visibility;
 static HashSet<int> keyframes=new(){30,86,129,182,197,219,235,246,254,260,271,280,294,305,314,322,349};
 static void Preview(int[] ix,bool samples){
  string work=Path.GetDirectoryName(stage),look=Path.Combine(work,"look");
  Directory.CreateDirectory(look);
  using var movie=samples?null:File.OpenHandle(Path.Combine(work,"comp.rgb"),FileMode.Create,FileAccess.Write,FileShare.Read);
  using var baseFile=File.OpenHandle(Path.Combine(stage,"plate.rgb"));
  using var matteFile=File.OpenHandle(Path.Combine(stage,"matte.gray"));
  Parallel.ForEach(ix,new ParallelOptions{MaxDegreeOfParallelism=8},n=>{
   var rgb=new byte[F*3];var mask=new byte[F];
   if(RandomAccess.Read(baseFile,rgb,(long)n*F*3)!=F*3||RandomAccess.Read(matteFile,mask,(long)n*F)!=F)throw new Exception("Truncated Godot footage");
   var b=Decode(n,"back");var a=Decode(n,"front");
   float time=n/30f,build=sm(.8f,6.47f,time)*sm(8.46f,8.11f,time);
   float blast=bell((time-8.48f)/.21f);
   float tide=sm(8.44f,9.05f,time)*sm(11.8f,9.78f,time);
   float heat=sm(3,8,time)*sm(8.86f,8.43f,time);
   for(int y=0,k=0;y<FH;y++)for(int x=0;x<FW;x++,k++){
    float u=(x+.5f)*.80f-.5f,v=(y+.5f)*.80f-.5f;
    var land=new V(rgb[k*3],rgb[k*3+1],rgb[k*3+2])/255;
    float cover=sat(mask[k]/253f);
    float dist=sq((u-X)/557)+sq((v-302)/405);
    float vignette=.12f*sat(dist);
    var tint=mix(new V(.73f,.85f,.93f),new V(.34f,.5f,.69f),sat(.68f*build+.94f*tide));
    float exposure=(1-vignette);
    // The following is stage lighting only. All FX pixels are read from the two PNG files above.
    var color=land*mix(tint,new V(.93f,.965f,1),cover)*exposure;
    float bounce=bell((v-Y)/130)*bell((u-X)/185);
    float wave=s(.034f*u+time*2.1f+1.87f*s(.042f*v-time*1.1f));
    float glimmer=sq(sq(.5f+.5f*s(v*.156f+.03f*u+wave*2.2f+time*2.64f)));
    color+=land*(Ice*(heat*.54f*bounce+.13f*build)+Star*(blast*.72f)+Aqua*(.18f+.24f*glimmer)*tide)*cover;
    color+=land*(Ice*(.2f*blast+(.07f+.34f*glimmer)*(.4f*build+tide)))*sm(590,463,v)*sm(401,464,v);
    color=over(color,sample(b,u,v),1-cover);
    color=over(color,sample(a,u,v));
    rgb[k*3]=u8(color.X);rgb[k*3+1]=u8(color.Y);rgb[k*3+2]=u8(color.Z);
   }
   if(!samples)RandomAccess.Write(movie,rgb,(long)n*F*3);
   if(samples||keyframes.Contains(n))Still(rgb,Path.Combine(look,n.ToString("D4")+".png"));
  });
 }
 static unsafe void Still(byte[] rgb,string path){
  using var bitmap=new Bitmap(FW,FH,PixelFormat.Format24bppRgb);
  var bm=bitmap.LockBits(new Rectangle(0,0,FW,FH),ImageLockMode.WriteOnly,PixelFormat.Format24bppRgb);
  for(int j=0,k=0;j<FH;j++){
   byte* p=(byte*)bm.Scan0+bm.Stride*j;
   for(int i=0;i<FW;i++,p+=3,k+=3){p[0]=rgb[k+2];p[1]=rgb[k+1];p[2]=rgb[k];}
  }
  bitmap.UnlockBits(bm);
  bitmap.Save(path,ImageFormat.Png);
 }
}
