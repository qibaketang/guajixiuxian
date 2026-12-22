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
 void Air(){
  float awake=.40f+.14f*s(t*1.62f)+.27f*charge+.65f*flow;
  float aura=reveal*vanish;
  // The flame bed on each side drifts up, hot in the middle, translucent
  // red at its fringe. It pulls inward before the central flash.
  for(int y=64;y<590;y++){
   float crop=sm(65,174,y)*sm(579,540,y);
   for(int x=0,k=y*W;x<W;x++,k++){
    float dx=x-X,dy=y-Y,d=Abs(dx),side=sm(-87,87,dx)*2-1;
    float m=noise(.014f*dx+.31f*t,.009f*dy+1.32f*t);
    float h=fog(.018f*d+m*1.15f+side,.011f*dy+.95f*t);
    float n=fog(.039f*d+.46f*t+h*1.53f,.018f*dy+2.31f*t+1.09f*m);
    float edge=sm(35,223,d)*sm(498,338,d);
    float bed=dy-78+14*s(.024f*dx-t)+20*h+9*m;
    float ground=edge*(.24f*bell(bed/45)+.13f*bell((bed+13*n)/15))*Max(0,.53f+n);
    float width=120+74*spin;
    float mantle=bell((dy+19+80*spin+117*h+65*n)/width)*edge*sm(114,20,dy);
    float hot=Max(0,.30f+.83f*n+.51f*h);
    float sky=mantle*(.115f+.85f*hot*hot);
    float eff=(awake*(1-close)+.39f*aura+.27f*sm(2.75f,3.55f,impact))*crop;
    back[k]+=mix(Cinnabar,Saffron,sm(.37f,1,hot))*(eff*sky);
    front[k]+=mix(Vermilion,Gold,sm(0,1,hot))*(eff*ground);
   }
  }
  float a=sm(7.03f,8.22f,t)*(1-opening);
  glow(front,X,cy,105+a*85,89+55*a,Saffron*(.041f+.078f*charge*(1-opening)+.25f*a));
  glow(back,X,cy,223,201,mix(Vermilion,Amber,close)*(.099f+.119f*flow));
  glow(front,X,Y+93,165+80*a,21+11*a,mix(Vermilion,Gold,a)*(.082f+.125f*a+.058f*aura));
 }
 // Start on the stone either side of the seat, curl through the rising
 // convection columns, then coast toward the emitter following a spiral.
 void EmberPath(float u,float side,float seed,float radius,float climb,out float x,out float y,out float z){
  float lift=s(PI*(u*.81f+.16f));
  float theta=1.7f*seed+u*u*4.19f+t*.54f;
  float d=radius*(1-u*u)*(1-close);
  float swirl=sm(.12f,.95f,u);
  x=X+side*d*l(.93f+.092f*s(theta*3),c(theta),swirl);
  y=cy+(1-close)*((87+35*seed)*(1-u)-lift*climb*s(PI*u))+.32f*d*side*s(theta)*swirl;
  z=side*s(theta);
 }
 void Sparks(){
  float total=(1-sm(7.89f,8.20f,t))+.44f*sm(10.56f,12,t);
  for(int i=0;i<436;i++){
   float q=rand(i*273+55),v=rand(441+i),h=rand(663+i),z=rand(111+i);
   float travel=fract(t/(3.11f+2.38f*z)+q);
   float side=(i%2==0)?1:-1;
   float life=sm(0,.14f,travel)*sm(1,.93f,travel);
   float size=.31f+1.02f*z*z;
   if(i<204){
    float radius=157+306*h,climb=74+208*v;
    EmberPath(travel,side,q,radius,climb,out var x,out var y,out var depth);
    float near=Max(FrontFlame(depth,x,y),Max(sm(350,403,y),sm(.17f,.48f,close)));
    V tone=mix(mix(Vermilion,Amber,h),Pearl,Max(sm(.47f,1,travel),v>.85f?1:close));
    float w=(.53f+.49f*sq(.5f+.5f*c(i+6.5f*t)))*life*total;
    w*=(.81f+.54f*travel+.38f*charge)*(1-.31f*flow);
    jewel(front,x,y,size,tone,w*near,sm(.76f,1,z));jewel(back,x,y,size,tone,w*(1-near),sm(.76f,1,z));
    if(z>.39f){
     for(int r=1;r<=27;r++){
      EmberPath(travel-r*.00124f,side,q,radius,climb,out var xx,out var yy,out _);
      V light=tone*w*(1-r/27f)*.27f;
      dab(front,xx,yy,light*near);dab(back,xx,yy,light*(1-near));
     }
    }
   }else{
    float xx=X+side*(112+h*349)+20*s(t*1.6f+q*8+4*travel);
    float yy=517-v*135-travel*(175+197*z)+9*s(t*1.79f+i);
    V tone=z>.76f?Amber:Vermilion;
    float power=life*(.24f+.51f*sq(c(t*2.36f+i)))*(1-.86f*close+.84f*reveal*vanish);
    jewel(back,xx,yy,size*.71f,tone,power,.29f);
    for(int j=1;j<10;j++)dab(back,xx-j*.13f*s(q*8+t),yy+j*.79f*z,tone*(.46f*power*(1-j*.1f)));
   }
  }
 }
}
