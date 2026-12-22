using System.Drawing.Imaging;
using var f=File.OpenRead(args[0]);
var data=new byte[180][];
var tmp=new byte[1280*800*3];
for(int i=0;i<180;i++){
 f.ReadExactly(tmp);
 var cur=new byte[640*400*3];data[i]=cur;
 for(int y=0,k=0;y<400;y++)for(int x=0;x<640;x++){
  int a=(2*y*1280+2*x)*3;
  for(int j=0;j<3;j++,a++)cur[k++]=(byte)((tmp[a]+tmp[a+3]+tmp[a+3840]+tmp[a+3843]+2)/4);
 }
 f.Position+=tmp.Length;
}
Gif.Save(args[1],640,400,data,7);
using var anim=Image.FromFile(args[1]);
var dim=FrameDimension.Time;
int n=anim.GetFrameCount(dim);
int duration=anim.GetPropertyItem(0x5100).Value.Chunk(4).Sum(x=>BitConverter.ToInt32(x,0));
Console.WriteLine($"GIF {anim.Width} x {anim.Height}, frames {n}, seconds {duration*.01}, bytes {new FileInfo(args[1]).Length}");
if(n!=180||duration!=1200)throw new Exception("Timing mismatch");
for(int i=0;i<n;i++)anim.SelectActiveFrame(dim,i);
