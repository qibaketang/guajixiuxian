partial class Bake {
 // Two asymmetric, tapering sleeves of vapour. Travelling folds and motes share one path.
 void Weave(){
  if(flow<=.001f)return;
  for(int arm=0;arm<2;arm++){
   float side=arm==0?-1:1;
   float lag=t-.055f*arm;
   float pull=sm(.31f,.782f,lag);
   float radius=(arm==0?286:267)*(1-.93f*pull);
   float strength=flow*(.76f+.24f*arm);
   float height=1-.83f*pull;
   float center(float q){
    float wave=s(q*5.1f+lag*3.8f+arm*2.1f);
    return cy+height*(s(q*PI)*(55*wave+12*s(q*11+lag*7)+11*side)-q*(52+38*arm));
   }
   float depth(float q)=>sm(.89f,.50f,q-.14f*pull);
   float width(float q)=>height*(53+42*sq(s(q*5+lag*3+side))+30*q);
   float edge(float q)=>sm(1,.69f,q)*sm(0,.11f,q);
   for(float dx=.25f;dx<radius;dx+=.5f){
    float q=dx/radius, x=X+side*dx, y=center(q);
    float w=width(q), f=depth(q), curl=q*10+lag*5+arm;
    float u=q+.071f*s(6.28f*q+lag*6)*s(PI*q);
    float warm=sm(.57f,.10f,q)*sm(.18f,.54f,lag);
    V tint=mix(mix(Aqua,Ice,.52f+.38f*s(curl)),Pearl,warm);
    V silver=mix(new V(.73f,1,.97f),Star,warm);
    float exposure=strength*edge(q);
    for(float h=-.5f;h<.5f;h+=.57f/w){
     float yy=y+w*(h+.033f*s(8*h+curl)+.02f*s(16*h+1.28f*curl));
     var src=cloud.get(arm==0?u:1-u,.5f+h);
     float sheen=sq(src.X)*src.Z;
     V value=mix(tint,silver,sheen)*(.13f+.29f*sq(src.Y)+.48f*sheen);
     value*=exposure*.38f*src.W*sm(.50f,.39f,Abs(h));
     dab(front,x,yy,value*f);
     dab(back,x,yy,value*(1-f));
    }
    // Sparse broken eddies on the inside of each curl.
    for(int i=0;i<3;i++){
     float yy=y+w*(.173f*s(curl+.71f*i)+.039f*s(q*19+t*9+i));
     V line=silver*(exposure*(.016f+.21f*sq(sq(s(curl+q*2+i)))));
     dab(front,x,yy,line*f); dab(back,x,yy,line*(1-f));
    }
   }
   for(int j=0;j<56;j++){
    int i=arm*1109+37*j;
    float seed=rand(i+99),shine=rand(i+276);
    float q=fract(rand(i+152)-lag*(.27f+.62f*seed));
    float x=X+side*radius*q;
    float y=center(q)+height*sq(q+.25f)*(rand(i+77)-.5f)*88+width(q)*.22f*s(9*q+lag*6+i);
    float f=depth(q);
    float size=.38f+1.31f*sq(shine);
    float opacity=strength*edge(q)*(.55f+.42f*s(t*9+i));
    V tint=mix(mix(Aqua,Ice,seed),Star,sm(.44f,.09f,q)+.34f*shine*q);
    jewel(front,x,y,size,tint,opacity*f,sq(shine));
    jewel(back,x,y,size,tint,opacity*(1-f),sq(shine));
   }
  }
 }
}
