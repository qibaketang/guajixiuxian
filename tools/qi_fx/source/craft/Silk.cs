partial class Bake {
 // Ribbon paths in a tilted volume. Each cross section rolls about its local axis;
 // its front and back are deposited on separate exposure plates.
 struct Section { public float x,y,z,u,v,w,bend,rot; }
 Section PathAt(int arm,float q){
  float j=arm, rank=arm%3;
  float turn=1.08f*t+spin*1.19f+close*2.6f+j*2.39996f;
  float angle=turn-q*(5.29f+.31f*rank);
  float ca=c(angle),sa=s(angle),billow=s(3.21f*angle+1.91f*t+4*j);
  float fall=.24f+.76f*sm(-.12f,.86f,q);
  float r=fall*(419-21*rank+14*billow+4*s(5*angle-1.4f*t));
  float z=sa;
  float pitch=.29f+.053f*c(j*2.37f+1.19f*t);
  float lift=-q*(131-43*rank)+17*s(j+t*1.41f+12*q)+14*billow+4*s(j+23*q);
  float tilt=.093f*c(j*1.63f+.8f*t);
  float roll=11*q+t*2.16f+2.58f*j;
  float width=(148+70*spin+26*s(j+q*9+.68f*t))*(.90f+.17f*c(j+7*q+t))*vsize;
  float x=X+(r*ca+10*s(q*11+t*1.82f+j))*vsize;
  float y=cy+(r*(pitch*sa+tilt*ca)+lift)*vsize;
  return new Section{x=x,y=y,z=z,u=width*(.64f*ca+.12f*s(6*q+1.1f*t+j)),
   v=width*(.79f+.18f*c(roll)+.14f*sa),w=width,
   bend=width*.064f*s(roll+.81f),rot=roll};
 }
 void Weave(){
  if(flow<.001f)return;
  for(int arm=0;arm<6;arm++){
   float level=arm<3?flow:sm(.25f+.093f*(arm-3),.89f,flow)*.71f;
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
    float heat=sat(.08f+.81f*close+.08f*s(q*19+t)+.14f*(1-q)+(arm==4?.22f:0));
    float bright=(.8f+.18f*s(q*17+t*3.1f+arm))*energy*edge*Min(.65f,jac*.85f+.085f);
    float side=sm(-.2f,.2f,a.z);
    float col=arm%2==0?q:1-q;
    float warp=.073f*s(q*6.28f+2.8f*t+arm)*s(q*PI);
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
     float scatter=(.095f+.26f*silk.Y*silk.Y+.93f*detail*detail);
     V colr=mix(hue,brightHue,detail*.76f)*scatter;
     float veil=bright*silk.W*sm(.5f,.39f,Abs(h));
     dab(front,xx,yy,colr*(veil*side));dab(back,xx,yy,colr*(veil*(1-side)));
    }
    // Luminous edge filaments follow the helical surface, thinning between bends.
    for(int k=0;k<4;k++){
     float h=.22f*s(q*9+arm*3.2f+t*1.7f+k*.72f)+.027f*k+.043f*c(curl+k);
     float yy=a.y+a.v*h+a.bend*s(5*h+curl*.46f);
     float xx=a.x+a.u*h;
     float light=.019f+.23f*sq(s(q*12+t*2.7f+arm+k));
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
    float side=sm(-.16f,.16f,a.z);
    jewel(front,xx,yy,size,tint,op*side,sm(.74f,1,u));
    jewel(back,xx,yy,size,tint,op*(1-side),sm(.74f,1,u));
   }
  }
 }
}
