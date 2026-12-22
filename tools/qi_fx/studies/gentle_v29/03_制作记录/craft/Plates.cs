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
   float border=sm(240,270,y)*sm(559,525,y);
   for(int x=0;x<W;x++,p+=4,k++){
    float bounds=border*sm(208,238,x)*sm(831,801,x);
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
}
