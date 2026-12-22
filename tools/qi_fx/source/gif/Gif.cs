using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.CompilerServices;
using System.Threading.Tasks;

public static class Gif
{
    const int K = 255; // reserve 255 for unchanged pixels
    struct Bin { public long R,G,B; public int N; }
    struct C
    {
        public float R,G,B,W;
        public C(float r,float g,float b,float w=1) { R=r; G=g; B=b; W=w; }
        public void Add(C c) { R+=c.R*c.W; G+=c.G*c.W; B+=c.B*c.W; W+=c.W; }
        public C Mean() => new C(R/W,G/W,B/W);
        [MethodImpl(MethodImplOptions.AggressiveInlining)]
        public float Distance(C c)
        {
            float r=R-c.R,g=G-c.G,b=B-c.B;
            return r*r+1.45f*g*g+.90f*b*b;
        }
    }

    // Fit all frames at once. Power compression prevents distant light glints
    // being starved of colours by large static mountains or dark sky.
    static C[] Palette(byte[][] frames)
    {
        var bins=new Bin[64*64*64];
        foreach (byte[] src in frames)
        for (int i=0;i<src.Length;i+=3)
        {
            int r=src[i],g=src[i+1],b=src[i+2];
            ref Bin h=ref bins[((r>>2)<<12)|((g>>2)<<6)|(b>>2)];
            int q=i/3; int w=((uint)(q/640-120)<48 && (uint)(q%640-309)<32)? 25:1; h.N+=w; h.R+=r*w; h.G+=g*w; h.B+=b*w;
        }
        var samples=new List<C>();
        C mean=default;
        foreach (var h in bins) if (h.N>0)
        {
            float f=1f/h.N;
            var c=new C(h.R*f,h.G*f,h.B*f,MathF.Pow(h.N,.69f));
            samples.Add(c); mean.Add(c);
        }
        var a=samples.ToArray();
        var pal=new C[K];
        pal[0]=mean.Mean();
        var err=new float[a.Length];
        Array.Fill(err,float.MaxValue);
        // Deterministic weighted farthest-point seeds, then Lloyd iterations.
        int n=Math.Min(K,a.Length);
        for (int k=1;k<n;k++)
        {
            float score=-1;
            for(int j=0;j<a.Length;j++)
            {
                float d=err[j]=Math.Min(err[j],a[j].Distance(pal[k-1]));
                float s=d*MathF.Sqrt(a[j].W);
                if (s>score) { score=s; pal[k]=a[j]; }
            }
        }
        var chosen=new int[a.Length];
        for (int pass=0;pass<10;pass++)
        {
            Parallel.For(0,a.Length,j=>chosen[j]=Nearest(a[j],pal,n));
            var sums=new C[n];
            for(int j=0;j<a.Length;j++) sums[chosen[j]].Add(a[j]);
            float shift=0;
            for(int k=0;k<n;k++) if (sums[k].W>0)
            {
                var next=sums[k].Mean();
                shift+=pal[k].Distance(next); pal[k]=next;
            }
            if (shift<.005f*n) break;
        }
        for(int k=0;k<K;k++)
        {
            var p=pal[k%n];
            pal[k]=new C(Math.Clamp(MathF.Round(p.R),0,255),Math.Clamp(MathF.Round(p.G),0,255),Math.Clamp(MathF.Round(p.B),0,255));
        }
        return pal;
    }
    static int Nearest(C c,C[] pal,int n)
    {
        int best=0; float dist=float.MaxValue;
        for(int k=0;k<n;k++)
        {
            float d=c.Distance(pal[k]);
            if (d<dist) { dist=d; best=k; }
        }
        return best;
    }
    static readonly int[] Bayer={
         0,48,12,60, 3,51,15,63, 32,16,44,28,35,19,47,31,
         8,56, 4,52,11,59, 7,55, 40,24,36,20,43,27,39,23,
         2,50,14,62, 1,49,13,61, 34,18,46,30,33,17,45,29,
        10,58, 6,54, 9,57, 5,53, 42,26,38,22,41,25,37,21};
    public static void Save(string filename,int width,int height,byte[][] frames,int delayCs)
    {
        if(width<1 || width>65535 || height<1 || height>65535 || frames==null || frames.Length==0 || delayCs<1 || delayCs>65535)
            throw new ArgumentException("Invalid GIF size, frame count or delay");
        int size=checked(width*height);
        foreach(var src in frames) if(src==null || src.Length!=checked(size*3))
            throw new ArgumentException("Every frame must be tightly packed RGB24");
        var pal=Palette(frames);
        var cache=new byte[1<<24];
        var prev=new byte[size]; var curr=new byte[size];
        using var file=new BinaryWriter(new BufferedStream(File.Create(filename),65536));
        void U(int x)=>file.Write((ushort)x);
        file.Write("GIF89a"u8); U(width); U(height); file.Write(new byte[]{247,0,0});
        foreach(var c in pal) { file.Write((byte)c.R);file.Write((byte)c.G);file.Write((byte)c.B); }
        file.Write(new byte[]{0,0,0,33,255,11}); file.Write("NETSCAPE2.0"u8);
        file.Write(new byte[]{3,1,0,0,0});
        var lzw=new Encoder(file);
        for(int f=0;f<frames.Length;f++)
        {
            var src=frames[f]; var last=frames[Math.Max(0,f-1)];
            Parallel.For(0,height,y=>{
                int row=(y&7)*8;
                for(int x=0,i=y*width;x<width;x++,i++)
                {
                    int j=i*3, r=src[j],g=src[j+1],b=src[j+2];
                    if(f!=0 && r==last[j] && g==last[j+1] && b==last[j+2]) { curr[i]=prev[i]; continue; }
                    // Screen-locked, neutral dither avoids temporal grain and colour speckle.
                    int d=((Bayer[row+(x&7)]*5+2)>>6)-2;
                    r=Math.Clamp(r+d,0,255);g=Math.Clamp(g+d,0,255);b=Math.Clamp(b+d,0,255);
                    int key=(r<<16)|(g<<8)|b;
                    int index=cache[key]-1;
                    if(index<0)
                    {
                        index=Nearest(new C(r,g,b),pal,K);
                        cache[key]=(byte)(index+1); // repeated writers always store the same byte
                    }
                    if(f>0 && prev[i]!=index){
var now=new C(r,g,b);
if(MathF.Sqrt(now.Distance(pal[prev[i]]))-MathF.Sqrt(now.Distance(pal[index]))<3.02f)index=prev[i];
}
curr[i]=(byte)index;
                }
            });
            int x0=0,y0=0,x1=width-1,y1=height-1;
            if(f!=0)
            {
                x0=width;y0=height;x1=y1=-1;
                for(int y=0,i=0;y<height;y++)
                for(int x=0;x<width;x++,i++)
                {
                    if(curr[i]==prev[i]) continue;
                    x0=Math.Min(x0,x);x1=Math.Max(x1,x);y0=Math.Min(y0,y);y1=y;
                }
                if(x1<0) x0=y0=x1=y1=0;
            }
            file.Write((byte)33);file.Write((byte)249);file.Write((byte)4);file.Write((byte)(f==0?4:5));
            U(f%3==1?6:7);file.Write((byte)255);file.Write((byte)0);
            file.Write((byte)44); U(x0); U(y0); U(x1-x0+1); U(y1-y0+1); file.Write((byte)0);
            lzw.Write(curr,prev,f!=0,width,x0,y0,x1,y1);
            (prev,curr)=(curr,prev);
        }
        file.Write((byte)59);
    }

    sealed class Encoder
    {
        readonly BinaryWriter output;
        readonly int[] keys=new int[8192], codes=new int[8192];
        readonly byte[] block=new byte[255];
        int length,bits,used,word;
        public Encoder(BinaryWriter output){this.output=output;}
        void Byte(byte b)
        {
            block[length++]=b;
            if(length==255) Flush();
        }
        void Flush()
        {
            if(length==0)return;
            output.Write((byte)length);output.Write(block,0,length);length=0;
        }
        void Emit(int code)
        {
            word|=code<<used; used+=bits;
            while(used>=8){ Byte((byte)word);word>>=8;used-=8; }
        }
        public void Write(byte[] pixels,byte[] prev,bool delta,int stride,int x0,int y0,int x1,int y1)
        {
            output.Write((byte)8);
            Array.Fill(keys,-1);bits=9;word=used=length=0;Emit(256);
            int next=258,prefix=-1;
            for(int y=y0;y<=y1;y++)
            for(int i=y*stride+x0,end=y*stride+x1;i<=end;i++)
            {
                int b=delta && pixels[i]==prev[i]?255:pixels[i];
                if(prefix<0){prefix=b;continue;}
                int key=(prefix<<8)|b;
                int h=(int)(unchecked((uint)key*2654435761u)>>19);
                while(keys[h]!=-1 && keys[h]!=key)h=(h+1)&8191;
                if(keys[h]==key){prefix=codes[h];continue;}
                Emit(prefix);
                if(next==(1<<bits) && bits<12)bits++;
                if(next<4096){keys[h]=key;codes[h]=next++;}
                else { Emit(256);bits=9;next=258;Array.Fill(keys,-1); }
                prefix=b;
            }
            Emit(prefix);
            if(next==(1<<bits) && bits<12)bits++;
            Emit(257);
            if(used!=0)Byte((byte)word);
            Flush(); output.Write((byte)0);
        }
    }
}
