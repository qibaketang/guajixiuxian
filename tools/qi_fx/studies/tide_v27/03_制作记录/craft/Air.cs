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
  float awake=.59f+.18f*s(t*1.16f)+.36f*charge+.51f*flow;
  float aura=reveal*vanish;
  for(int y=115;y<587;y++){
   for(int x=0,k=y*W;x<W;x++,k++){
    float dx=x-X,dy=y-Y,d=Abs(dx),side=sm(-87,87,dx)*2-1;
    float turn=t*.84f+side*1.63f;
    float m=noise(.009f*dx+1.41f*turn,.016f*dy-.36f*t);
    float h=fog(.014f*d+t*.68f+side,.021f*dy+.44f*t+m*1.35f);
    float n=fog(.022f*d+.95f*t+m,.034f*dy+side+1.38f*h);
    float edge=sm(54,217,d)*sm(528,390,d);
    float bed=dy-93+12*s(.017f*dx-turn)+21*h+14*m;
    float ground=edge*(.14f*bell(bed/37)+.12f*bell((bed+9*n)/13))*Max(0,.57f+n);
    float bank=dy+59+32*s(turn+.017f*d)+21*s(.027f*d-2*turn)+48*m+23*h;
    float fold=bank+27*s(.026f*bank+.021f*d-turn)+23*n;
    float sky=edge*Max(0,.56f+.39f*h+.51f*n)*(.22f*bell(bank/74)+.18f*bell(fold/19)+.14f*bell((fold-3)/7));
    float crop=sm(115,165,y)*sm(586,550,y);
    float eff=(awake*(1-close)+.54f*aura+.31f*sm(2.75f,3.55f,impact))*crop;
    back[k]+=mix(Waters,Ice,.25f+.21f*n)*(eff*sky);
    front[k]+=mix(Aqua,Ice,.17f)*(eff*ground);
    if(aura>0){
     float rise=dy+125+49*s(dx*.018f-1.53f*t)+67*m+22*n;
     float breath=bell(rise/117)*Max(0,.38f+n+h*.74f)*sm(505,278,d)*aura;
     back[k]+=mix(Ice,Aqua,sm(168,401,d))*(.47f*breath*crop);
    }
   }
  }
  float a=sm(7.03f,8.31f,t)*(1-opening);
  glow(front,X,cy,105+a*85,89+55*a,Ice*(.037f+.061f*charge*(1-opening)+.23f*a));
  glow(back,X,cy,223,201,mix(Waters,Ice,close)*(.095f+.097f*flow));
  glow(front,X,Y+93,165+80*a,21+11*a,mix(Aqua,Pearl,a)*(.074f+.115f*a+.058f*aura));
 }
 // Side-lit particles become droplets as they approach the camera.
 static void Droplet(V[] plane,float x,float y,float r,float bright,V hue){
  if(bright<.01f)return;
  if(r<1.44f){jewel(plane,x,y,r,hue,bright,.32f);return;}
  glow(plane,x,y,3.8f*r,3.9f*r,hue*(bright*.12f));
  for(int j=(int)(y-1.52f*r-1);j<=y+1.52f*r+1;j++){
   for(int i=(int)(x-r-2);i<=x+r+2;i++){
    if(i<0||i>=W||j<0||j>=H)continue;
    float u=(i-x)/r,v=(j-y)/(r*1.18f),d=Sqrt(u*u+v*v);
    float rim=bell((d-.85f)/.22f)*(.78f-.22f*c(3*u-2*v));
    float glare=bell((u+.27f)/.38f)*bell((v+.45f)/.32f);
    plane[j*W+i]+=bright*(hue*rim+.4f*Waters*bell(d)+Pearl*(glare*3.7f));
   }
  }
 }
 void Sparks(){
  float total=1-sm(7.86f,8.25f,t)+.64f*sm(10.63f,12,t);
  for(int i=0;i<255;i++){
   float q=rand(i*273+55),v=rand(441+i),h=rand(663+i),z=rand(111+i);
   float u=fract(t/(2.85f+2.29f*z)+q),side=(i%2==0)?1:-1;
   float dx=(126+309*h)*(1-sq(u))+25*s(q*T+6*u+t)*s(PI*u);
   float dy=(99+q*19)*(1-u)-(78+228*v)*s(PI*u)+16*s(9*u+t*1.02f)*s(PI*u);
   float x=X+side*dx*(1-close),y=cy+dy*(1-close);
   float life=sm(0,.14f,u)*sm(1,.94f,u);
   float value=(.47f+.53f*sq(.5f+.5f*c(i+3.2f*t)))*life*total;
   float size=.41f+1.65f*z*z+2.86f*Pow(z,11);
   float near=Max(sm(.52f,.84f,u),Max(sm(327,371,y),sm(.19f,.44f,close)));
   V tone=mix(mix(Aqua,Ice,h),Pearl,sm(.45f,.94f,u));
   float energy=value*(.81f+.39f*u+.52f*charge)*(1-.3f*flow);
   Droplet(front,x,y,size,energy*near,tone);
   Droplet(back,x,y,size,energy*(1-near),tone);
   if(z<.6f)continue;
   for(int r=1;r<=27;r++){
    float du=.00087f*r,p=u-du;
    float xx=X+side*((126+309*h)*(1-sq(p))+25*s(q*T+6*p+t)*s(PI*p))*(1-close);
    float yy=cy+((99+q*19)*(1-p)-(78+228*v)*s(PI*p)+16*s(9*p+t*1.02f)*s(PI*p))*(1-close);
    V rad=tone*energy*(1-r/27f)*.31f;
    dab(front,xx,yy,rad*near);dab(back,xx,yy,rad*(1-near));
   }
  }
 }
}
