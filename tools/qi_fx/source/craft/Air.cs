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
     back[k]+=mix(Gold,Aqua,sm(168,401,d))*(.47f*breath*crop);
    }
   }
  }
  float a=sm(7.03f,8.31f,t)*(1-opening);
  glow(front,X,cy,105+a*85,89+55*a,Gold*(.037f+.061f*charge*(1-opening)+.23f*a));
  glow(back,X,cy,223,201,mix(Waters,Gold,close)*(.095f+.097f*flow));
  glow(front,X,Y+93,165+80*a,21+11*a,mix(Aqua,Gold,a)*(.074f+.115f*a+.058f*aura));
 }
 void Sparks(){
  float total=(1-sm(7.79f,8.23f,t))+.34f*sm(10.56f,12,t);
  for(int i=0;i<365;i++){
   float q=rand(i*273+55),v=rand(441+i),h=rand(663+i),z=rand(111+i);
   float travel=fract(t/(3.81f+2.38f*z)+q);
   float u=1-sq(1-travel);
   float side=(i%2==0)?1:-1;
   float turn=side*2+6.28f*v+3*travel;
   float radius=(1-travel*travel)*(165+312*h)*(1-close);
   float x=X+side*radius*(.92f+.105f*s(turn+1.12f*t));
   float y=cy+(v-.63f)*radius*.73f-(54+57*q+23*c(turn+3*t))*s(PI*travel)*(1-close);
   float life=sm(0,.16f,travel)*sm(1,.86f,travel);
   float energy=(.47f+.53f*sq(.5f+.5f*c(i+4.5f*t+turn)))*life*total;
   float size=.36f+1.11f*z*z;
   if(i<196){
    float near=Max(sm(.36f,.59f,travel),Max(sm(339,391,y),sm(.02f,.16f,close)));
    V tone=mix(mix(Aqua,Ice,h),Pearl,Max(sm(.4f,1,travel),v>.78f?1:close));
    float w=energy*(.71f+.58f*u+.42f*charge)*(1-.39f*flow);
    jewel(front,x,y,size,tone,w*near,sm(.72f,1,z));jewel(back,x,y,size,tone,w*(1-near),sm(.72f,1,z));
    if(z>.47f){
     // Each point leaves a short exposure trail on its trajectory.
     for(int r=1;r<=24;r++){
      float delta=r*.0011f,from=travel-delta,pr=(1-from*from)*(165+312*h)*(1-close);
      float xx=X+side*pr*(.92f+.105f*s(turn-3*delta+t*1.12f));
      float yy=cy+(v-.63f)*pr*.73f-(54+57*q+23*c(turn-3*delta+3*t))*s(PI*from)*(1-close);
      dab(front,xx,yy,tone*w*near*(1-r/24f)*.24f);dab(back,xx,yy,tone*w*(1-near)*(1-r/24f)*.24f);
     }
    }
   }else{
    float xx=X+side*(111+h*367)+24*s(t+q*8);
    float yy=489-v*214-travel*(68+111*z)+19*s(t*1.37f+i);
    var tone=z>.73f?Amber:Ice;
    jewel(back,xx,yy,size*.72f,tone,life*(.21f+.25f*sq(c(t*2+i)))*(1-.72f*close+.72f*reveal*vanish),.44f);
    if(i%11==0)glow(front,xx,yy+21,3+7*h,3+7*h,tone*(.12f*life*total));
   }
  }
 }
}
