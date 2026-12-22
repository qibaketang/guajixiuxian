partial class Bake {
 void Heart(){
  float energy=sm(0,.61f,t)*sm(.47f,.04f,impact);
  if(energy<=0)return;
  float r=orb*(1+.027f*s(t*12));
  float turn=t*.84f+close*2.47f;
  float reach=r*1.58f;
  V hue=mix(Aqua,new V(1,.708f,.291f),sm(.15f,.76f,t));
  for(int y=(int)(cy-reach);y<=cy+reach;y++)for(int x=(int)(X-reach);x<=X+reach;x++){
   float a=(x-X)/r,b=(y-cy)/r,d=Sqrt(a*a+b*b);
   if(d>1.56f)continue;
   float w=turn+.52f*d+.12f*c(d*8+3*t);
   var im=seal.get(.5f+(a*c(w)-b*s(w))*.234f,.5f+(a*s(w)+b*c(w))*.234f);
   float heat=sm(.27f,.95f,im.Y);
   float v=im.W*(.18f+.44f*heat+1.2f*sq(im.Z));
   V color=mix(hue,Star,heat)*v+Star*(1.87f*bell(d/.43f))+hue*bell(d/.93f)*.44f;
   front[x+W*y]+=color*(energy*sm(1.55f,1.26f,d));
  }
  glow(front,X,cy,2.42f*r,2.03f*r,hue*(energy*.25f));
  glow(front,X,cy,71,57,Pearl*(.32f*pulse));
  glow(front,X,cy,72,1.83f,Star*(.72f*pulse));
  glow(front,X,cy,15,10,Star*(.81f*pulse));
  glow(back,X,cy,146,90,hue*(.17f*energy));
 }
 void Shock(){
  if(impact<0)return;
  const float y0=396;
  float reach=1-Pow(1-sat(impact/.92f),2.42f);
  float radius=26+252*reach;
  float height=radius*.387f,axis=y0+29*reach;
  float amplitude=sm(0,.146f,impact)*sm(.97f,.22f,impact);
  if(amplitude>0)for(int y=(int)(axis-height*1.28f);y<=axis+height*1.28f;y++){
   for(int x=(int)(X-radius);x<=X+radius;x++){
    float a=(x-X)/radius,b=(y-axis)/height;
    float warp=.072f*s(7*a-3.2f*impact)+.032f*c(15*a+3.7f*impact)
      +.062f*noise(a*7-1.5f*impact,b*5+.77f*impact);
    var tex=nova.get(.5f+.5f*a,.5f+.5f*b+warp);
    float rim=tex.W*(.12f+.35f*sq(tex.Y)+1.10f*sq(tex.Z))*sm(1,.88f,Abs(a));
    float f=sm(-.36f,.24f,b);
    float gold=sat(.87f-.85f*reach+.16f*s(a*4+2*impact));
    V tint=mix(mix(Aqua,Pearl,gold),new V(.85f,1,.94f),sm(.35f,1,tex.Z));
    V light=tint*(rim*amplitude*.79f);
    front[x+W*y]+=light*(.15f+.85f*f);
    back[x+W*y]+=light*(1-f);
   }
  }
  // Faster initial lift gives way to a few drifting motes above the cuffs.
  for(int i=0;i<118;i++){
   float seed=rand(97+i),u=rand(167+i),v=rand(380+i);
   float age=impact-.13f*seed;
   float life=.51f+.56f*v;
   if(age<=0||age>=life)continue;
   float rr=(63+198*u)*(1-Exp(-4.72f*age));
   float theta=T*rand(752+i);
   float x=X+rr*c(theta)+age*12*s(i+age*7);
   float y=y0+rr*s(theta)*.43f-age*(21+82*seed);
   float strength=sm(0,.10f,age)*sm(life,.17f,age)*(.58f+.33f*s(i+age*11));
   var plane=s(theta)<0&&seed<.50f?back:front;
   jewel(plane,x,y,.40f+1.12f*sq(v),mix(Aqua,Star,u),strength,sq(v));
  }
 }
}
