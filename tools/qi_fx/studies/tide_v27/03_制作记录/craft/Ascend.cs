partial class Bake {
 // A short, foamy crown of water. Water sheets leave the centre in opposite
 // directions. Lower sections travel out first; torn tips lag and fall back.
 void Surge(){
  if(impact<.018f||impact>3.58f)return;
  for(int layer=0;layer<2;layer++){
   float delay=layer*.32f;
   for(int x=0;x<W;x++){
    float dx=x-X,side=2*sm(-128,128,dx)-1,d=Abs(dx);
    float age=impact-delay-.061f*(side+1);
    if(age<=.025f||age>2.92f)continue;
    float wave=sm(.02f,.34f,age)*sm(2.86f,.77f,age);
    float spread=1-Exp(-3.11f*age);
    float radius=64+(layer==0?443:353)*spread;
    if(d>=radius)continue;
    float launch=sm(0,.73f,age);
    float height=(layer==0?463:291)*(.31f+.69f*launch)*(.74f+.26f*sm(2.33f,.84f,age));
    float origin=374+123*spread+62*sq(Max(0,age-.77f));
    float crest=27*s(7.7f*d/radius-2.3f*age+side+layer*2);
    float kx=dx/radius,local=d/radius;
    for(int y=Math.Max(0,(int)(origin-height*1.1f-40));y<H&&y<origin+64;y++){
     float lift=(origin-y)/height;
     float h=noise(local*8.7f-1.12f*age,lift*5-.35f*age);
     float m=fog(local*21-4*h-2.7f*age,lift*13-1.9f*age);
     float shift=.042f*h+.017f*m;
     float u=.5f+.5f*kx*(1+.07f*lift+shift+.05f*s(lift*12-2.3f*age));
     float v=1-lift+crest/height+shift;
     if(layer>0)u=1-u;
     var tex=splash.get(u,v);
     if(tex.W<.002f)continue;
     float torn=sm(.98f,.85f,v)*sm(0,.046f,v)*sm(1,.84f,local);
     float spray=sm(.2f,.91f,tex.X);
     float silt=sm(2.71f,1.5f,age+.68f*m+.4f*lift);
     float depth=tex.W*torn*wave*silt*(layer==0?1.14f:.71f);
     V hue=mix(mix(Waters,Aqua,tex.Y),Pearl,spray);
     V color=hue*depth*(.34f+.32f*tex.Z+spray*.96f);
     float near=layer==0?.18f*sm(291,424,y):sm(299,438,y);
     front[x+W*y]+=color*near;
     back[x+W*y]+=color*(1-near);
    }
   }
  }
  // Separate trajectories give the heavy drops enough time to fall into
  // the shallows. Smaller droplets leave a veil of spray over the bank.
  for(int i=0;i<655;i++){
   float a=rand(7761+i),b=rand(1028+i),z=rand(4507+i),q=rand(i*217);
   float sign=(i%2==0)?1:-1;
   float age=impact-a*.61f-.09f;
   if(age<=0)continue;
   float lift=67+287*b*b,baseY=487+36*q;
   float life=1.05f+1.58f*Sqrt(b);
   float p=age/life;
   float speed=137+337*z;
   float dx=sign*speed*(.13f*a+(1-.13f*a)*(1-Exp(-2.44f*p)));
   float x=X+dx;
   float y=l(378,baseY,p)-4*p*(1-p)*lift;
   float w=.8f+.19f*s(6*t+q*8);
   float energy=w*sm(0,.092f,p)*sm(1,.74f,p)*sm(3.47f,2.7f,impact);
   var color=mix(Aqua,Pearl,b);
   var plane=i%5==0?front:back;
   float size=.34f+2.96f*Pow(q,3);
   if(p<1){
    Droplet(plane,x,y,size,energy,color);
    if(q>.58f&&p<.26f){
     for(int k=1;k<23;k++){
      float g=p-.00083f*k;
      float xp=X+sign*speed*(.13f*a+(1-.13f*a)*(1-Exp(-2.44f*g)));
      float yp=l(378,baseY,g)-4*g*(1-g)*lift;
      dab(plane,xp,yp,color*energy*(1-k/23f)*.39f);
     }
    }
   }else if(age<life+.46f&&q>.64f){
    float u=(age-life)/.46f;
    float r=(9+32*q)*Sqrt(u);
    for(int j=0;j<96;j++){
     float angle=j*T/96;
     dab(front,x+r*c(angle),baseY+.18f*r*s(angle),Ice*(.26f*(1-u)*sm(0,.18f,u)*sm(3.51f,2.72f,impact)));
    }
   }
  }
 }
}
