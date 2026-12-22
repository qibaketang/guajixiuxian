partial class Bake{
 void Heart(){
  float r=orb*(1+.046f*s(4.25f*t)+.020f*c(t*9.2f)+.011f*s(t*14.6f));
  float phase=t*.84f+charge*2+close*1.73f;
  float mag=.81f+.34f*charge+.21f*hold-.51f*opening;
  // Advect the incandescent seed upward. Golden curls form its corona.
  for(int y=(int)(cy-3.26f*r);y<=cy+r*.38f;y++)for(int x=(int)(X-r*1.50f);x<=X+r*1.5f;x++){
   float b=(cy-y)/r,a=(x-X)/r;
   float warp=fog(2*a-s(b*3+t*4)*.35f,1.17f*b-3.8f*t);
   float flick=fog(a*4+warp,b*1.97f-5.1f*t);
   float dx=a+.184f*b*s(b*3-5*t)+.42f*warp;
   float flame=bell(dx/(1.17f-.26f*b))*sm(-.31f,.47f,b)*sm(3.21f,1.34f,b);
   float heat=sat(.62f+.85f*flick+.39f*warp-b*.19f);
   front[x+y*W]+=mix(Vermilion,Amber,heat)*(mag*flame*heat*1.46f);
  }
  float reach=r*1.61f;
  for(int y=(int)(cy-reach);y<=cy+reach;y++)for(int x=(int)(X-reach);x<=X+reach;x++){
   float a=(x-X)/r,b=(y-cy)/r,d=Sqrt(a*a+b*b);
   if(d>1.58f)continue;
   float w=phase+.62f*d+.16f*c(d*8+2*t);
   var im=seal.get(.5f+(a*c(w)-b*s(w))*.234f,.5f+(a*s(w)+b*c(w))*.234f);
   float heat=sm(.27f,.95f,im.Y);
   float v=im.W*(.22f+.42f*heat+1.28f*sq(im.Z));
   float m=bell(d/.42f);
   float edge=Max(0,1-Abs(d-.94f)/.27f);
   var color=mix(Vermilion,Pearl,heat)*v;
   color+=Star*(2.96f*m)+Saffron*bell(d/.93f)*.56f;
   color+=Gold*(edge*.12f*(1+s(d*13+t*5+4*a)));
   front[x+W*y]+=color*(mag*sm(1.55f,1.26f,d));
  }
  glow(front,X,cy,2.2f*r,1.82f*r,Gold*(.23f*mag));
  glow(front,X,cy,3.63f*r,.11f*r+.52f,Pearl*(.16f+.17f*bell((t-8.15f)/.25f)));
  for(int k=0;k<116;k++){
   float v=rand(k*191+1),q=rand(k+141),h=fract(t*.52f+v);
   float theta=T*q+t*(2.31f+q*.76f)+3*hold;
   float rr=r*(.91f+.86f*h)+9*h;
   float dx=c(theta)*rr,dy=s(theta)*rr*(.71f+v*.39f);
   jewel(front,X+dx,cy+dy,.4f+.57f*q,Star,sm(7,7.98f,t)*sm(8.42f,8.28f,t)*s(h*PI),q*q);
  }
 }
 void Shock(){
  if(impact<-.19f)return;
  const float y0=376;
  glow(front,X,y0,156,135,Gold*(pulse*1.49f));
  glow(front,X,y0,96,90,Star*(pulse*1.95f));
  glow(front,X,y0,316,3.2f,Pearl*(pulse*1.26f));
  glow(front,X,y0,342,19,Amber*(pulse*.47f));
  glow(back,X,y0,330,269,Amber*(pulse*.78f));
  glow(front,X,y0,10.6f,145,Star*(pulse*.50f));
  if(impact<0)return;
  // Upward jets split above the lap and yield to the bird. The hot rim
  // reaches the side of the frame before the last sparks go out.
  if(impact<1.61f){
   float span=1-Exp(-impact*4.6f);
   float power=sm(0,.19f,impact)*sm(1.6f,.29f,impact);
   for(int y=42;y<468;y++)for(int x=0;x<W;x++){
    float dx=x-X,d=Abs(dx);
    float fraction=d/(67+413*span);
    if(fraction>=1)continue;
    float up=y0-y;
    float plume=(47*fraction+162*sq(fraction)+16*s(.03f*dx-4*impact))*span;
    float turbulence=fog(.018f*dx-.80f*impact,.014f*up-3.13f*impact);
    float strands=fog(.031f*dx+1.2f*turbulence,.027f*up-5*impact);
    float shape=bell((up-plume+99*turbulence+33*strands)/(48+87*fraction));
    float rim=sm(1,.66f,fraction)*sm(42,130,y)*sm(468,420,y);
    float flame=sat(.64f+strands+.39f*turbulence);
    float frontWeight=.44f*sm(213,371,y)*sm(.8f,.21f,impact);
    V light=mix(Vermilion,Pearl,flame*flame)*power*rim*shape*flame*1.84f;
    front[x+y*W]+=light*frontWeight;
    back[x+y*W]+=light*(1-frontWeight);
   }
  }
  for(int j=0;j<2;j++){
   float age=impact-j*.18f;if(age<=0||age>1.28f)continue;
   float reach=1-Pow(1-age/1.28f,3.26f);
   float r=63+(j==0?579:466)*reach;
   float hh=r*(j==0?.29f:.53f);
   float exposure=sm(0,.09f,age)*sm(1.25f,.33f,age)*(j==0?1.26f:.69f);
   float axisY=y0+(j==0?61:-112)*reach;
   for(int y=Math.Max(0,(int)(axisY-hh*1.3f));y<H&&y<=axisY+hh*1.3f;y++){
    for(int x=Math.Max(0,(int)(X-r));x<W&&x<=X+r;x++){
     float a=(x-X)/r,b=(y-axisY)/hh;
     float shear=age*1.33f+1.7f*j;
     float wind=noise(a*8-shear,b*6+shear);
     float shift=.068f*s(8*a-2.2f*age)+.031f*c(16*a+age)+.087f*wind;
     float u=.5f+.5f*a*(j==0?1:-1),v=.5f+.5f*b+shift;
     V4 tex=nova.get(u,v);
     float rim=tex.W*(.14f+.34f*sq(tex.Y)+1.12f*sq(tex.Z))*sm(1,.88f,Abs(a));
     float side=sm(-.36f,.26f,b)*sm(200,325,y);
     V tone=mix(j==0?Saffron:Vermilion,j==0?Pearl:Amber,sm(.2f,1,tex.Z));
     V radiance=tone*(rim*exposure);
     front[y*W+x]+=radiance*(.18f+.82f*side)*sm(191,295,y);
     back[y*W+x]+=radiance*(1-side);
    }
   }
  }
  // A spray of sparks leaves the same emission point; drag slows them after the impulse.
  for(int i=0;i<1040;i++){
   float a=T*rand(217+i*13),z=rand(451+i),v=rand(i*7+343),q=rand(i+917);
   float age=impact-.123f*q;
   if(age<0)continue;
   float life=.76f+2.15f*z;
   float expo=sm(0,.075f,age)*sm(life,.24f*life,age);
   if(expo<=.005f)continue;
   float travel=1-Exp(-age*(2.25f+1.26f*z));
   float speed=134+439*v;
   float r=speed*travel;
   float dx=c(a)*r,dy=s(a)*r*(i%4!=0?.25f+.28f*q:.94f);
   float x=X+dx+16*age*s(6*age+q*16),y=y0+dy-18*age*age-(27+79*z)*age;
   V tone=mix(Vermilion,Star,q*q);
   float intensity=expo*(.48f+.86f*sq(s(5*t+q*25)))*(.45f+.59f*z);
   float side=sm(62,115,Abs(dx))*sm(186,317,y)*(dy<0&&q<.70f?0:1);
   float size=.34f+1.32f*v*v;
   jewel(front,x,y,size,tone,intensity*side,v*v);
   jewel(back,x,y,size,tone,intensity*(1-side),v*v);
   if(age<.56f){
    for(int k=1;k<=44;k++){
     float u=k/44f;
     float xx=x-dx*u*.31f*(1-travel),yy=y-dy*u*.31f*(1-travel);
     V trail=tone*(.17f*intensity*(1-u)*sm(.56f,0,age));
     dab(front,xx,yy,trail*side);
     dab(back,xx,yy,trail*(1-side));
    }
   }
  }
 }
}
