partial class Bake {
 // HDR radiance deposition, all positions measured on the shared animation canvas.
 static void dab(V[] data,float x,float y,V color){
  if(x<1||y<1||x>=W-1||y>=H-1)return;
  int i=(int)x,j=(int)y,k=i+j*W;float a=x-i,b=y-j;
  data[k]+=color*((1-a)*(1-b));data[k+1]+=color*(a*(1-b));
  data[k+W]+=color*((1-a)*b);data[k+W+1]+=color*(a*b);
 }
 static void glow(V[] data,float x,float y,float w,float h,V color){
  int i0=Math.Max(0,(int)(x-w*2.2f)),i1=Math.Min(W-1,(int)(x+w*2.2f));
  for(int j=Math.Max(0,(int)(y-h*2.2f));j<=Min(H-1,(int)(y+h*2.2f));j++){
   V power=color*bell((j-y)/h);
   for(int i=i0;i<=i1;i++)data[i+j*W]+=power*bell((i-x)/w);
  }
 }
 static void jewel(V[] data,float x,float y,float size,V tone,float energy,float glint=0){
  if(energy<.01f)return;
  glow(data,x,y,7*size,7*size,tone*(energy*.125f));
  glow(data,x,y,2.33f*size,2.33f*size,tone*(energy*.40f));
  glow(data,x,y,size+.24f,size+.24f,mix(tone,Star,.47f)*(energy*1.9f));
  if(glint>.02f){
   var light=mix(tone,Star,.32f)*glint*energy*.48f;
   glow(data,x,y,7.9f*size,.48f+.23f*size,light);
   glow(data,x,y,.48f+.23f*size,4.8f*size,light*.83f);
  }
 }
}
