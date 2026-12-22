partial class Bake {
 void Spirit(){
  if(impact<.13f||vanish==0)return;
  float fade=sm(.17f,.88f,impact)*vanish;
  float progress=sm(.24f,1.57f,impact);
  const float mid=511,w=483;
  float y0=9+20*(1-progress);

  // Rays between the crown, sleeve and distant shoulder. Broad, uneven beams.
  for(int y=0;y<410;y++)for(int x=16;x<W-16;x++){
    int k=x+y*W;
    float dx=x-mid,dy=y-y0-139;
    float h=fog(.012f*x-.28f*t,.015f*y+t*.48f);
    float d=Sqrt(dx*dx+dy*dy);
    float a=Atan2(dy,dx),u=a+.025f*impact;
    float ray=.5f+.5f*s(u*44+1.11f*s(a*18)+.78f*impact);
    float haze=bell(d/200)*(.41f+.38f*h)+.171f*bell((d-117)/27);
    float shaft=(.148f*sq(sq(ray))+.082f*sq(.5f+.5f*c(a*109+impact)))*(.88f+.47f*h)*sm(64,142,d)*sm(368,118,d+55*h);
    back[k]+=mix(Amber,Pearl,.47f)*(haze+shaft)*fade*sm(409,327,y);
    float v=(y-y0)/(w/1.5f),xx=dx/w+.5f;
    if(xx<=0||xx>=1||v<=0||v>=1)continue;
    const float aa=.00059f; V4 src=(avatar.get(xx-aa,v-aa)+avatar.get(xx+aa,v-aa)+avatar.get(xx-aa,v+aa)+avatar.get(xx+aa,v+aa))*.25f;
    float boundary=(1-v)*.73f+.18f*h+.12f*Abs(dx)/w;
    float grow=sm(boundary-.18f,boundary+.11f,progress);
    float fringe=bell((boundary-progress)/.077f)*sm(1,.84f,progress);
    float spark=sm(.2f,1,src.Z);
    float flowband=.76f+.24f*c(t*5+dy*.047f+1.2f*h);
    float opacity=src.W*sm(0,.028f,Min(xx,1-xx))*sm(1,.73f,v)*grow*fade;
    float bright=sm(.78f,.99f,src.X)*sm(.69f,.94f,src.Y);
    V color=new V(src.X,src.Y,src.Z);
    color=V.Max(V.Zero,(color-new V(.61f))*1.67f+new V(.47f,.43f,.38f));
    color=mix(color,Ice,.16f*sm(.51f,.85f,v));
    face[k]=new V4(color,opacity*(.46f+.42f*bright));
    V edge=mix(Gold,Star,spark);
    back[k]+=edge*opacity*(.12f+.41f*bright*bright*flowband+1.68f*fringe);
    float shine=bell((dy-146+175*(impact-.88f)+25*h)/22);
    back[k]+=Pearl*opacity*shine*.62f;
  }
  float crest=sm(1.04f,1.59f,impact)*vanish;
  for(int i=-1;i<=1;i++){
   float a=1+.16f*s(t*3+i*1.1f);
   float x=mid+i*195,y=i==0?y0+51:y0+180;
   glow(back,x,y,42,41,Gold*.57f*crest*a);
   jewel(back,x,y,2.7f,Pearl,crest*a,1);
   glow(back,x,y,37,.75f,Pearl*crest*a*.81f);
  }
  for(int i=0;i<475;i++){
    float q=rand(781+i*7),v=rand(i+799),start=rand(i*47);
    float a=1.32f+.94f*v,life=(impact-start*1.68f)/a;
    if(life<0||life>1)continue;
    float x=mid+(i%2==0?1:-1)*(48+316*q+27*s(i+2.94f*life));
    float y=377-168*v-(110+186*q)*life;
    float energy=fade*s(PI*life)*(.28f+.76f*sq(s(t*4.4f+i)));
    jewel(back,x,y,.31f+1.19f*v*v,mix(Amber,Star,v),energy,v*v);
  }
  // Pearl mist flares behind the two arms, followed by a falling trail of gold.
  for(int j=0;j<2;j++)for(int y=118;y<458;y++)for(int x=25;x<488;x++){
   float u=x/487f;
   float angle=7*u+1.74f*t+j;
   float d=(y-343+98*u+54*s(angle)+15*c(angle*2.2f));
   float v=.5f+d/241f;
   if(v<=0||v>=1)continue;
   var tex=cloud.get(u,v);
   int k=(int)(mid+(j==0?1:-1)*x)+W*y;
   V color=mix(Aqua,Pearl,sm(.42f,.95f,tex.X));
   back[k]+=color*tex.W*(.23f+.47f*sq(tex.X))*sm(.09f,.41f,u)*sm(.97f,.74f,u)*fade*sm(118,149,y)*sm(457,417,y);
  }
 }
}
