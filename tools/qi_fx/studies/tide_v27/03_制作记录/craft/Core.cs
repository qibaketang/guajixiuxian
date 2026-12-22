partial class Bake{
 void Heart(){
  float r=orb*(1+.036f*s(4.3f*t)+.016f*c(t*8.6f));
  float phase=t*.84f+charge*2+close*1.73f;
  float mag=.81f+.34f*charge+.21f*hold-.51f*opening;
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
   float swell=bell((d-.89f+.023f*s(6*a+4*b+t*4))/.048f);
   float cusp=bell((a+.4f)/.28f)*bell((b+.51f+.58f*a)/.11f);
   var color=mix(Waters,Ice,heat)*v;
   color+=mix(Pearl,Star,hold)*(2.57f*m)+Aqua*bell(d/.93f)*.43f;
   color+=Ice*(edge*.38f*(1+s(d*13+t*5+4*a)))+Pearl*(swell*.81f+cusp*1.8f);
   front[x+W*y]+=color*(mag*sm(1.55f,1.26f,d));
  }
  glow(front,X,cy,2.2f*r,1.82f*r,Ice*(.28f*mag));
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
  glow(front,X,y0,412,3.9f,Pearl*(pulse*1.46f));
  glow(front,X,y0,342,19,Ice*(pulse*.47f));
  glow(back,X,y0,330,269,Ice*(pulse*.78f));
  glow(front,X,y0,7.6f,178,Star*(pulse*.52f));
  if(impact<0)return;
  for(int j=0;j<2;j++){
   float age=impact-j*.18f;if(age<=0||age>1.28f)continue;
   float reach=1-Pow(1-age/1.28f,3.26f);
   float r=63+(j==0?579:466)*reach;
   float hh=r*(j==0?.35f:.257f);
   float exposure=sm(0,.09f,age)*sm(1.25f,.33f,age)*(j==0?1.26f:.69f);
   float axisY=y0+(j==0?37:89)*reach;
   for(int y=Math.Max(0,(int)(axisY-hh*1.3f));y<H&&y<=axisY+hh*1.3f;y++){
    for(int x=Math.Max(0,(int)(X-r));x<W&&x<=X+r;x++){
     float a=(x-X)/r,b=(y-axisY)/hh;
     float shear=age*1.33f+1.7f*j;
     float wind=noise(a*8-shear,b*6+shear);
     float shift=.068f*s(8*a-2.2f*age)+.031f*c(16*a+age)+.087f*wind;
     float u=.5f+.5f*a*(j==0?1:-1),v=.5f+.5f*b+shift;
     V4 tex=nova.get(u,v);
     float rim=tex.W*(.14f+.34f*sq(tex.Y)+1.12f*sq(tex.Z))*sm(1,.88f,Abs(a));
     float side=sm(-.36f,.26f,b);
     V tone=mix(j==0?Aqua:Waters,j==0?Pearl:Ice,sm(.2f,1,tex.Z));
     V radiance=tone*(rim*exposure);
     front[y*W+x]+=radiance*(.32f+.68f*side);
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
   float x=X+dx-16*age*age,y=y0+dy+26*age*age-41*age*z;
   V tone=mix(Aqua,Pearl,q);
   float intensity=expo*(.48f+.86f*sq(s(5*t+q*25)))*(.45f+.59f*z);
   var plane=dy<0&&q<.75f?back:front;
   jewel(plane,x,y,.34f+1.32f*v*v,tone,intensity,v*v);
   if(age<.56f){
    for(int k=1;k<=44;k++){
     float u=k/44f;
     dab(plane,x-dx*u*.31f*(1-travel),y-dy*u*.31f*(1-travel),tone*(.17f*intensity*(1-u)*sm(.56f,0,age)));
    }
   }
  }
 }
}
