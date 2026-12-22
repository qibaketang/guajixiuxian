partial class Bake {
 // Ribbon paths in a tilted volume. Each cross section rolls about its local axis;
 // its front and back are deposited on separate exposure plates.
 struct Section { public float x,y,z,u,v,w,bend,rot; }
 // Two intertwined updrafts. Their trailing edges peel off into two long
 // plumes. The outer turns accelerate into the palm before ignition.
 Section PathAt(int arm,float q){
  int pair=arm/2;
  float j=arm, hand=arm%2==0?1:-1;
  float turn=1.82f-1.19f*t-1.84f*spin-2.72f*close;
  float curl=q*7.68f+turn+.16f*s(9*q-2.3f*t)+.19f*s(3*q+1.3f*t);
  float angle=curl+(arm%2)*PI+(pair==1?.53f:0);
  float ca=c(angle),sa=s(angle);
  float billow=s(q*15-3.9f*t+1.3f*j)+.36f*s(q*28-6.4f*t+2*j);
  float rad=(175+196*sm(.01f,.54f,q)+19*billow)*(1-.2f*sm(.76f,1,q));
  if(pair==1)rad*=.80f+.09f*c(8*q-t);
  float rise=(121+174*spin+34*s(1.56f*t+j))*q;
  float x=rad*ca, y=92-rise+rad*.187f*sa+19*billow+(pair==1?19:0);
  float z=sa, tangent=.50f*ca+.14f*s(5*q+t+j);
  float roll=14*q-3.3f*t+j*1.84f;
  float width=(134+87*spin+21*billow)*(pair==0?1:.61f)*(.92f+.18f*c(roll));
  if(pair==2){
   // A pair of feathery flames turns outward and then lifts at the tips.
   float wing=sm(.03f,.80f,q), flap=22*s(1.8f*t-8*q+j);
   x=hand*(57+347*wing+18*billow-36*sm(.77f,1,q));
   y=107-(104+269*spin)*q*q-51*s(PI*q)+flap;
   z=.85f-2*wing;
   tangent=hand*(.06f+.83f*wing);
   width=(106+92*spin+26*billow)*(1-.30f*q);
  }
  width*=vsize*(.72f+.28f*sm(.7f,.16f,q));
  return new Section{x=X+x*vsize,y=cy+y*vsize,z=z,
   u=width*tangent,v=width*(.78f+.18f*c(roll)+.11f*z),w=width,
   bend=width*.070f*s(roll+.81f),rot=roll};
 }
 // Keep the face readable when the ascending stream rolls toward the camera.
 static float FrontFlame(float z,float x,float y){
  float protect=sm(152,63,Abs(x-X))*sm(345,265,y);
  return sm(-.27f,.27f,z)*(1-protect);
 }
 void Weave(){
  if(flow<.001f)return;
  for(int arm=0;arm<6;arm++){
   float level=arm<2?flow:(arm<4?sm(.23f,.88f,flow)*.76f:sm(.13f,.87f,spin)*flow*.96f);
   if(level<.001f)continue;
   int nu=(int)((arm<4?2910:1640)*vsize+270),nv=(int)(239*vsize+26);
   float energy=(1.10f+.64f*spin+.36f*close)*level;
   var prev=PathAt(arm,0);
   for(int j=1;j<nu;j++){
    float q=j/(float)nu;
    var a=PathAt(arm,q);
    float dx=a.x-prev.x,dy=a.y-prev.y;
    float jac=Abs(dx*a.v-dy*a.u)/nv;
    float edge=sm(0,.14f,q)*sm(1,.72f,q)*(.76f+.24f*s(PI*q));
    float heat=sat(.16f+.74f*close+.14f*s(16*q-3.1f*t+arm)+.13f*(1-q));
    float bright=(.84f+.20f*s(q*22-t*4.7f+arm))*energy*edge*Min(.89f,jac*.84f+.069f);
    float warp=.087f*s(q*6.28f-3.1f*t+arm)*s(q*PI);
    float curl=13*q-3.27f*t+arm;
    V hue=mix(Cinnabar,Saffron,heat);
    V brightHue=mix(Amber,Star,heat);
    for(int k=0;k<nv;k++){
     float h=k/(float)nv-.50f;
     float rip=a.bend*s(h*5+curl*.67f)+a.w*.026f*s(h*18+q*23-t*5+arm);
     float xx=a.x+a.u*h+rip*.45f,yy=a.y+a.v*h+rip;
     V4 silk=cloud.get(q+warp,.5f+h);
     if(silk.W<.015f)continue;
     float detail=sm(.15f,.97f,silk.Y)*(.68f+.32f*silk.Z);
     float scatter=.09f+.25f*sq(silk.X)+1.13f*detail;
     V colr=mix(hue,brightHue,detail*.90f)*scatter;
     float veil=bright*silk.W*sm(.5f,.39f,Abs(h));
     float side=FrontFlame(a.z,xx,yy);
     dab(front,xx,yy,colr*(veil*side));dab(back,xx,yy,colr*(veil*(1-side)));
    }
    // Narrow hot filaments break up as they cross cooler folds.
    for(int k=0;k<4;k++){
     float h=.21f*s(q*10+arm*3.2f-t*2.7f+k*.72f)+.026f*k+.04f*c(curl+k);
     float yy=a.y+a.v*h+a.bend*s(5*h+curl*.67f);
     float xx=a.x+a.u*h;
     float light=.014f+.28f*sq(s(q*12-t*3.7f+arm+k));
     V v=mix(Saffron,brightHue,k==0?.88f:heat)*Min(1,Sqrt(dx*dx+dy*dy))*edge*energy*light;
     float side=FrontFlame(a.z,xx,yy);
     dab(front,xx,yy,v*side);dab(back,xx,yy,v*(1-side));
    }
    prev=a;
   }
   for(int i=0;i<114;i++){
    float id=i*.71f+arm;int key=arm*210+i;
    float q=fract(rand(key+74)+t*(.16f+.11f*rand(key+99))+.3f*close);
    var a=PathAt(arm,q);
    float op=energy*sm(0,.17f,q)*sm(1,.73f,q)*(.11f+.64f*sq(s(t*3.3f+id)));
    float u=rand(197+key),v=rand(541+key);
    float spread=(v-.5f)*(.39f+.56f*u)+.075f*s(t*1.8f+i);
    float xx=a.x+a.u*spread+vsize*16*s(t*2+i);
    float yy=a.y+a.v*spread+vsize*(18*s(t*1.8f+i*3)-49*q*u);
    float size=.23f+1.27f*u*u;
    V tint=mix(mix(Vermilion,Amber,u),Pearl,Max(close,v>.84f?1:0));
    float side=FrontFlame(a.z,xx,yy);
    jewel(front,xx,yy,size,tint,op*side,sm(.78f,1,u));
    jewel(back,xx,yy,size,tint,op*(1-side),sm(.78f,1,u));
   }
  }
 }
}
