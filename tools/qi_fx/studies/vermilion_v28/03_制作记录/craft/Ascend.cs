partial class Bake {
 // A fixed chest and two banks of flight feathers. The elbow opens first,
 // the longer primaries catch up, then drift on the rising current.
 const float BirdX=510f, Span=367f, BodyH=427f;
 float Shoulder(float reach){
  float lag=impact-.18f*reach;
  return (1-sm(.35f,1.30f,lag))*.72f +.085f*s(3.2f*lag+1.44f);
 }
 float Rise(float d, float side) {
  float r=sm(.18f,1,d);
  float a=impact-.28f*r;
  return 13+58*(1-sm(.19f,1.13f,impact))-19*sm(2.25f,3.58f,impact)
      +r*(sm(1.14f,1.52f,a)*(18+17*s(5.1f*a-2*d))+104*Shoulder(d)+11*s(4.6f*a+side*.4f)+5*s(6.9f*a-5*d));
 }
 float WingX(float reach){
  float r=sm(.19f,1,reach), flap=Shoulder(reach);
  return Span*reach*(1-.36f*r*flap*flap);
 }
 void Spirit(){
  if(impact<=.14f||impact>3.56f)return;
  float a=impact, light=sm(.14f,.75f,a)*vanish;
  float open=sm(.16f,1.40f,a);
  V ember=new V(1,.104f,.018f), glaze=new V(1,.33f,.037f);
  // The heated air behind the fire spirit picks up fan-shaped rays.
  for(int y=0;y<495;y++)for(int x=29;x<W-29;x++){
   float dx=x-BirdX,dy=y-269;
   float u=dx/410,v=dy/259, r=Sqrt(u*u+v*v);
   if(r>1.39f)continue;
   float m=fog(x*.009f-.27f*a,y*.013f+1.42f*a);
   float angle=Atan2(u,v);
   float ray=angle+.018f*m+.013f*s(7*angle+1.6f*a);
   float shaft=sq(sq(.5f+.5f*c(57*ray+.71f*a)))+.33f*sq(sq(.5f+.5f*s(103*ray-1.52f*a)));
   float lift=bell((v+.06f+.67f*Abs(u)+.17f*m)/.59f)*sm(.05f,.40f,Abs(u));
   float value=bell(r/1.05f)*(.35f+.18f*m)+(.23f*shaft+.095f)*lift;
   back[x+y*W]+=ember*(value*light*sm(1.38f,.83f,r)*sm(1.34f,.72f,r+.67f*(1-open)));
  }
  for(int x=125;x<897;x++){
   float dx=x-BirdX, side=dx>=0?1:-1, d=Abs(dx)/Span;
   // Solve projected wing span at this screen column.
   float q=d;
   for(int i=0;i<5;i++)q+=d-WingX(q)/Span;
   if(q>1)continue;
   float u=.5f+.5f*q*side;
   float y0=Rise(q,side);
   float h=BodyH*(1-.055f*sm(.41f,1,q)*Shoulder(q));
   for(int y=Math.Max(0,(int)y0);y<Min(H,y0+h);y++){
    int k=x+W*y;
    float v=(y-y0)/h;
    const float sx=.00040f, sy=.00065f;
    var tex=(avatar.get(u-sx,v-sy)+avatar.get(u+sx,v-sy)+avatar.get(u-sx,v+sy)+avatar.get(u+sx,v+sy))*.25f;
    if(tex.W<.024f)continue;
    float w=fog(dx*.026f+.18f*a,y*.029f+a*1.84f);
    float plume=noise(dx*.069f-.38f*a,y*.046f+3.4f*a);
    // The ignition wave moves from the breast up the neck and out along the quills.
    float distance=q*.72f+.63f*(1-v)+.10f*w+.03f*plume;
    float birth=.14f+.86f*distance;
    float expiry=2.94f+.24f*(1-v)-.37f*q+.29f*w+.14f*plume;
    float life=sm(birth-.16f,birth+.09f,a)*sm(expiry+.35f,expiry-.09f,a)*vanish;
    float edge=bell((a-birth)/.102f)+.60f*bell((a-expiry)/.129f);
    float alpha=tex.W*sm(.02f,.15f,tex.W)*sm(1,.94f,q)*sm(1,.79f,v)*life;
    if(alpha<.0001f)continue;
    float glint=bell((a-1.19f-.66f*q+.061f*w+.14f*v)/.113f);
    float shaft=sm(.37f,.98f,tex.Y)*sm(.71f,.99f,tex.X);
    float fire=.81f+.115f*w+.075f*plume+.10f*s(y*.061f+6*a+3*w);
    V pigment=new(tex.X*1.06f,tex.Y*1.03f,tex.Z*.96f);
    face[k]=new V4(pigment,alpha*(.91f+.08f*shaft));
    back[k]+=(ember*(.126f*fire)+glaze*(.102f+.083f*w)*tex.Y
              +mix(Amber,Pearl,shaft)*((.28f+glint*1.33f)*shaft+1.29f*edge))*alpha;
   }
  }
  // The eye and the two rows of glowing flight feathers light at different times.
  float eye=sm(.91f,1.14f,a)*sm(3.14f,2.56f,a)*(.35f+.82f*bell((a-1.44f)/.24f));
  float eyeX=BirdX-Span*.1211f,eyeY=Rise(.1211f,-1)+BodyH*.294f;
  jewel(back,eyeX,eyeY,1.41f,Gold,eye,1);
  glow(back,eyeX,eyeY,16,.65f,Pearl*eye*.45f);
  // Each cinder detaches from an actual painted feather, then takes a
  // ballistic outward path with upward convection and a short glowing tail.
  for(int i=0;i<2250;i++){
   float u=rand(i*3+117), v=rand(i*7+3251);
   var src=avatar.get(u,v);
   if(src.W<.26f)continue;
   float side=u<.5f?-1:1,d=Abs(u-.5f)*2;
   float seed=rand(i*37+1103);
   float birth=.36f+.62f*d+.4f*(1-v)+1.93f*seed;
   float life=.45f+1.04f*rand(i*13+99);
   float dt=a-birth, f=dt/life;
   if(f<=0||f>=1)continue;
   float drift=rand(i*11+500),flame=rand(4003+i);
   float vx=side*(37+132*drift),vy=62+147*flame;
   float opacity=sm(0,.16f,f)*sm(1,.51f,f)*sm(3.58f,3.19f,a);
   float px=BirdX+side*WingX(d)+vx*dt*(1-.33f*dt)+19*s(6.7f*dt+i)*dt;
   float py=Rise(d,side)+BodyH*v-vy*dt-17*dt*dt;
   if(py<0)continue;
   float size=.33f+1.09f*sq(flame);
   V hue=mix(ember,Pearl,drift);
   jewel(back,px,py,size,hue,opacity*(.34f+.82f*drift),sq(drift));
   for(int j=0;j<10;j++){
    float age=j*.0036f;
    dab(back,px-vx*age,py+vy*age,hue*(opacity*(1-j*.1f)*.43f));
   }
  }
 }
}
