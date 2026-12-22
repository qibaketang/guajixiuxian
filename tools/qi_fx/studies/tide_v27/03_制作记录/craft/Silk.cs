partial class Bake {
 // Two currents race in from the back, rise into staggered crests and
 // spill into the foreground. q follows a streamline upstream from the palms.
 struct Section { public float x,y,z,u,v,w,bend; }
 void Stream(int arm,float q,out float dx,out float dy,out float z){
  float sign=(arm&1)==0?1:-1;
  float lag=t-((arm&1)==0?.41f:0)-.19f*(arm/2);
  float run=lag*2.06f+q*9.2f;
  float surge=.5f+.5f*s(run+.64f*c(lag*1.65f));
  float bend=PI*q+.22f*s(2*PI*q)+.094f*c(run+1.2f)*s(PI*q);
  float crest=bell((q-.62f+.034f*c(1.43f*lag))/.174f);
  float spill=78*s(PI*2*q)+15*c(run*1.8f)*s(PI*q);
  float tilt=sign*21*c(1.31f*lag+q);
  float radius=401+22*s(run+2)+13*s(1.78f*run);
  float a=s(bend),swim=sm(0,.32f,q);
  if(arm<2){
   dx=sign*(radius*a-83*sm(.55f,1,q));
   dy=spill-(90+110*surge)*crest+tilt*swim-56*sm(.68f,1,q);
  }else if(arm<4){
   dx=sign*((radius-56)*s(bend*1.21f)+32*s(run+2)*swim);
   dy=.71f*spill-(112+124*surge)*crest+(-68+tilt)*swim-41*s(5*q);
  }else{
   dx=sign*(radius-42+39*s(3*lag))*s(bend*1.22f);
   dy=77*swim+spill*.62f-(76+62*surge)*crest+tilt*swim;
  }
  z=.415f-q+.046f*c(lag+arm)+.018f*s(run);
 }
 Section PathAt(int arm,float q){
  Stream(arm,q,out float x,out float y,out float z);
  Stream(arm,q+.002f,out float nx,out float ny,out _);
  float dx=nx-x,dy=ny-y,n=1/Sqrt(dx*dx+dy*dy+.24f);
  float roll=11*q+t*2.16f+2.58f*arm;
  float width=(138+61*spin+31*s(arm+q*9+1.76f*t))*(arm<2?1.21f:arm<4?.86f:.66f)*vsize;
  float sign=(arm&1)==0?1:-1;
  return new Section{x=X+x*vsize,y=cy+y*vsize,z=z,u=width*(-.87f*dy*n*sign+.17f*c(roll)),
   v=width*(.82f*dx*n*sign+.15f*s(roll)),w=width,bend=width*.047f*s(roll+.81f)};
 }
 void Weave(){
  if(flow<.001f)return;
  for(int arm=0;arm<6;arm++){
   float level=sm(.035f*arm,(arm<2?.75f:1),flow)*(arm<2?1.17f:arm<4?.88f:.73f);
   if(level<.001f)continue;
   int nu=(int)(2520*vsize+284),nv=(int)(213*vsize+24);
   float energy=(.86f+.58f*spin+.32f*close)*level;
   var prev=PathAt(arm,0);
   for(int j=1;j<nu;j++){
    float q=j/(float)nu;
    var a=PathAt(arm,q);
    float dx=a.x-prev.x,dy=a.y-prev.y;
    float jac=Abs(dx*a.v-dy*a.u)/nv;
    float edge=bell((q-.5f)/.47f)*sm(0,.13f,q)*sm(1,.79f,q);
    float blue=sm(.49f,.9f,.5f+.5f*c(q*11+t+arm*1.81f));
    float heat=.47f*sq(close);
    float bright=(.8f+.18f*s(q*17+t*3.1f+arm))*energy*edge*Min(.65f,jac*.85f+.085f);
    float side=sm(-.087f,.087f,a.z);
    float col=arm%2==0?q:1-q;
    float warp=.088f*s(q*7+3.5f*t+arm)*s(q*PI);
    float curl=1.87f*t+arm+13*q;
    V hue=mix(mix(Aqua,Waters,blue),Gold,heat);
    V brightHue=mix(new V(.82f,1,1),new V(1,.93f,.68f),heat);
    for(int k=0;k<nv;k++){
     float h=k/(float)nv-.50f;
     float rip=a.bend*s(5*h+curl*.46f)+a.w*.021f*s(h*18+q*14+t*3+arm);
     float xx=a.x+a.u*h+rip*.37f,yy=a.y+a.v*h+rip;
     V4 silk=cloud.get(col+warp,.5f+h);
     if(silk.W<.018f)continue;
     float detail=sm(.52f,1,silk.X)*(.7f+.3f*silk.Z);
     float scatter=(.14f+.37f*silk.Y*silk.Y+1.08f*detail*detail);
     V colr=mix(hue,brightHue,detail*.76f)*scatter;
     float veil=bright*silk.W*sm(.5f,.39f,Abs(h));
     dab(front,xx,yy,colr*(veil*side));dab(back,xx,yy,colr*(veil*(1-side)));
    }
    // Caustic fragments break up between folds of the wave.
    for(int k=0;k<4;k++){
     float h=.22f*s(q*9+arm*3.2f+t*1.7f+k*.72f)+.027f*k+.043f*c(curl+k);
     float yy=a.y+a.v*h+a.bend*s(5*h+curl*.46f);
     float xx=a.x+a.u*h;
     float light=.014f+.26f*sq(sq(s(q*17+t*3.4f+arm+k)));
     V v=mix(brightHue,Pearl,k==0?.67f:heat*.66f)*Min(1,Sqrt(dx*dx+dy*dy))*edge*energy*light;
     dab(front,xx,yy,v*side);dab(back,xx,yy,v*(1-side));
    }
    prev=a;
   }
   for(int i=0;i<86;i++){
    float id=i*.71f+arm;int key=arm*210+i;
    float q=fract(rand(key+74)-t*(.18f+.13f*rand(key+99))-.39f*close);
    var a=PathAt(arm,q);
    float op=energy*sm(0,.17f,q)*sm(1,.73f,q)*(.14f+.66f*sq(s(t*2.5f+id)));
    float u=rand(197+key),v=rand(541+key);
    float spread=(v-.5f)*(.39f+.56f*u)+.075f*s(t*1.8f+i);
    float xx=a.x+a.u*spread+vsize*16*s(t*2+i);
    float yy=a.y+a.v*spread+vsize*18*s(t*1.8f+i*3);
    float size=.27f+1.42f*u*u;
    V tint=mix(mix(Ice,Star,u),Pearl,Max(close,v>.70f?1:0));
    float side=sm(-.087f,.087f,a.z);
    jewel(front,xx,yy,size,tint,op*side,sm(.74f,1,u));
    jewel(back,xx,yy,size,tint,op*(1-side),sm(.74f,1,u));
   }
  }
 }
}
