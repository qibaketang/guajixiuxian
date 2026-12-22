partial class Bake{
 // Filter sub-pixel highlights first, then integrate a broad optical halo
 // in two passes at quarter scale. Avoid clipping the brighter overlapping folds.
 void Diffuse(V[] plane){
  const int w=W/4,h=H/4;
  var field=new V[w*h];var tmp=new V[w*h];
  for(int y=1;y<H-1;y++)for(int x=1,k=y*W+1;x<W-1;x++,k++){
   var light=V.Min(plane[k],new V(1.25f));
   field[x/4+(y/4)*w]+=light*.0625f;
  }
  for(int r=0;r<2;r++){
    for(int j=3;j<h-3;j++)for(int i=3,k=w*j+3;i<w-3;i++,k++){
     tmp[k]=(field[k]*20+(field[k-1]+field[k+1])*15+(field[k+2]+field[k-2])*6+field[k+3]+field[k-3])*(1/64f);
    }
    for(int j=3;j<h-3;j++)for(int i=3,k=w*j+3;i<w-3;i++,k++){
     field[k]=(tmp[k]*20+(tmp[k-w]+tmp[k+w])*15+(tmp[k-2*w]+tmp[k+2*w])*6+tmp[k-3*w]+tmp[k+3*w])*(1/64f);
    }
  }
  float mag=.24f+.11f*flow-.16f*pulse;
  for(int y=6;y<H-6;y++)for(int x=6,k=y*W+6;x<W-6;x++,k++){
    float xx=(x-1.5f)*.25f,yy=(y-1.5f)*.25f;
    int i=(int)xx,j=(int)yy,m=i+j*w;
    V glow=mix(mix(field[m],field[m+1],xx-i),mix(field[m+w],field[m+w+1],xx-i),yy-j);
    plane[k]=plane[k]*.93f+glow*mag;
  }
 }
}
