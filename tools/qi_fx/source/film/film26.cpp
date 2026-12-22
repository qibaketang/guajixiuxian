// Preview encoder for 12 s at 1280x800 / 30 Hz. Build under VS 2022 x64 Native Tools.
// cl.exe /nologo /W3 /std:c++17 /O2 /EHsc /utf-8 film26.cpp /link mfplat.lib mfreadwrite.lib mfuuid.lib ole32.lib
// film26.exe input.rgb output.mp4 16000
// Input is raw top-down RGB24. BT.709 limited NV12, silent MP4. Use a new output name.
// --test in place of input.rgb runs a moving test card. --check verifies an existing MP4.
#define NOMINMAX
#include <windows.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mferror.h>
#include <mfreadwrite.h>
#include <wrl/client.h>
#include <codecapi.h>
#include <filesystem>
#include <stdexcept>
#include <algorithm>
#include <cstdio>
#include <cmath>
#include <cstdint>
#include <vector>
#include <fstream>
#include <string>
using Microsoft::WRL::ComPtr;
using namespace std;
namespace fs=std::filesystem;
constexpr int W=1280,H=800,R=30,Frames=360,Bytes=W*H*3;
constexpr DWORD Capacity=W*H*3/2;
constexpr LONGLONG frame_time(int n){return (10000000LL*n+R/2)/R;}
#define HR(x) do { auto hr=(x); if(FAILED(hr)){ fprintf(stderr,"HRESULT %08lX at line %d: %s\n",(long)hr,__LINE__,#x);throw runtime_error("Media Foundation failure");} }while(0)
using Pixel=unsigned char;
void makeNV12(const Pixel *src,Pixel *dst){
    // BT.709 limited-range transfer in 16.16 fixed-point. Chroma is averaged over 2x2 pixels.
    for(int y=0;y<H;y+=2){
        for(int x=0;x<W;x+=2){
            int sumR=0,sumG=0,sumB=0;
            const int pos=y*W+x;
            for(int d:{0,1,W,W+1}){
                const auto *p=src+3*(pos+d);
                int r=p[0],g=p[1],b=p[2];
                dst[pos+d]=(11966*r+40254*g+4064*b+32768)/65536+16;
                sumR+=r; sumG+=g; sumB+=b;
            }
            const int c=W*H+y/2*W+x;
            dst[c]=(-6596*sumR-22188*sumG+28784*sumB+131072+128*262144)/262144;
            dst[c+1]=(28784*sumR-26144*sumG-2640*sumB+131072+128*262144)/262144;
        }
    }
}
void testCard(Pixel *src,int n){
    for(int y=0;y<H;++y)for(int x=0;x<W;++x){
        auto *p=src+3*(y*W+x);
        bool focus=(x-120-n*3)*(x-120-n*3)+(y-200)*(y-200)<50*50;
        p[0]=x<W/2?(y>=H/2?8:214):60;
        p[1]=x>=W/2?(y>=H/2?218:140):22;
        p[2]=(y>=H/2?235:46);
        if(focus) p[0]=p[1]=p[2]=245;
    }
}
void typeBase(IMFMediaType *m,GUID codec){
    HR(m->SetGUID(MF_MT_MAJOR_TYPE,MFMediaType_Video));
    HR(m->SetGUID(MF_MT_SUBTYPE,codec));
    HR(MFSetAttributeSize(m,MF_MT_FRAME_SIZE,W,H));
    HR(MFSetAttributeRatio(m,MF_MT_FRAME_RATE,R,1));
    HR(MFSetAttributeRatio(m,MF_MT_PIXEL_ASPECT_RATIO,1,1));
    HR(m->SetUINT32(MF_MT_INTERLACE_MODE,MFVideoInterlace_Progressive));
    HR(m->SetUINT32(MF_MT_YUV_MATRIX,MFVideoTransferMatrix_BT709));
    HR(m->SetUINT32(MF_MT_TRANSFER_FUNCTION,MFVideoTransFunc_709));
    HR(m->SetUINT32(MF_MT_VIDEO_PRIMARIES,MFVideoPrimaries_BT709));
    HR(m->SetUINT32(MF_MT_VIDEO_NOMINAL_RANGE,MFNominalRange_16_235));
}
void encode(const fs::path &file,const fs::path &out,bool test,int bitrate){
    ComPtr<IMFAttributes> attr;
    ComPtr<IMFSinkWriter> writer;
    HR(MFCreateAttributes(&attr,3));
    HR(attr->SetUINT32(MF_SINK_WRITER_DISABLE_THROTTLING,TRUE));

    HR(MFCreateSinkWriterFromURL(out.c_str(),nullptr,attr.Get(),&writer));
    ComPtr<IMFMediaType> output,input;
    HR(MFCreateMediaType(&output));
    typeBase(output.Get(),MFVideoFormat_H264);
    HR(output->SetUINT32(MF_MT_AVG_BITRATE,bitrate));
    HR(output->SetUINT32(MF_MT_MPEG2_PROFILE,eAVEncH264VProfile_High));
    DWORD stream;
    HR(writer->AddStream(output.Get(),&stream));
    HR(MFCreateMediaType(&input));typeBase(input.Get(),MFVideoFormat_NV12);
    HR(input->SetUINT32(MF_MT_DEFAULT_STRIDE,W));
    HR(input->SetUINT32(MF_MT_FIXED_SIZE_SAMPLES,1));
    HR(input->SetUINT32(MF_MT_SAMPLE_SIZE,Capacity));
    HR(writer->SetInputMediaType(stream,input.Get(),nullptr));
    HR(writer->BeginWriting());
    vector<Pixel> src(Bytes);
    ifstream data;
    if(!test){data.open(file,ios::binary); if(!data) throw runtime_error("open rgb failed");}
    for(int count=0;count<Frames;++count){
        if(test)testCard(src.data(),count);
        else if(!data.read((char*)src.data(),Bytes))throw runtime_error("short RGB input file");
        ComPtr<IMFMediaBuffer> buf;
        HR(MFCreateMemoryBuffer(Capacity,&buf));
        BYTE *ptr=nullptr;
        HR(buf->Lock(&ptr,nullptr,nullptr));
        makeNV12(src.data(),ptr);
        HR(buf->Unlock());
        HR(buf->SetCurrentLength(Capacity));
        ComPtr<IMFSample> sm;
        HR(MFCreateSample(&sm));
        HR(sm->AddBuffer(buf.Get()));
        HR(sm->SetSampleTime(frame_time(count)));
        HR(sm->SetSampleDuration(frame_time(count+1)-frame_time(count)));
        HR(writer->WriteSample(stream,sm.Get()));
        if((count+1)%90==0) {printf("Encoded %d frames\n",count+1);fflush(stdout);}
    }
    HR(writer->Finalize());
}

void verify(const fs::path &out,bool test){
    ComPtr<IMFSourceReader> reader;
    HR(MFCreateSourceReaderFromURL(out.c_str(),nullptr,&reader));
    ComPtr<IMFMediaType> nat;
    constexpr DWORD stream=MF_SOURCE_READER_FIRST_VIDEO_STREAM;
    HR(reader->GetNativeMediaType(stream,0,&nat));
    GUID sub;
    HR(nat->GetGUID(MF_MT_SUBTYPE,&sub));
    if(sub!=MFVideoFormat_H264) throw runtime_error("Bad subtype");
    UINT32 w,h,fr,frd;
    HR(MFGetAttributeSize(nat.Get(),MF_MT_FRAME_SIZE,&w,&h));
    HR(MFGetAttributeRatio(nat.Get(),MF_MT_FRAME_RATE,&fr,&frd));
    printf("H.264 %ux%u @ %u/%u fps, matrix %u primaries %u transfer %u range %u\n",w,h,fr,frd,
        MFGetAttributeUINT32(nat.Get(),MF_MT_YUV_MATRIX,0),MFGetAttributeUINT32(nat.Get(),MF_MT_VIDEO_PRIMARIES,0),
        MFGetAttributeUINT32(nat.Get(),MF_MT_TRANSFER_FUNCTION,0),MFGetAttributeUINT32(nat.Get(),MF_MT_VIDEO_NOMINAL_RANGE,0));
    if(w!=W||h!=H||fr!=R*frd) throw runtime_error("dimension or frame rate mismatch");
    ComPtr<IMFMediaType> type;
    HR(MFCreateMediaType(&type));
    HR(type->SetGUID(MF_MT_MAJOR_TYPE,MFMediaType_Video));HR(type->SetGUID(MF_MT_SUBTYPE,MFVideoFormat_NV12));
    HR(reader->SetCurrentMediaType(stream,nullptr,type.Get()));
    int n=0;double err=0;LONGLONG begin=0,last=0;
    vector<Pixel> expected(Capacity),rgb(Bytes);
    while(true){
        ComPtr<IMFSample> sm;
        DWORD flags=0;LONGLONG stamp;
        HR(reader->ReadSample(stream,0,nullptr,&flags,&stamp,&sm));
        if(flags & MF_SOURCE_READERF_ENDOFSTREAM)break;
        if(flags & MF_SOURCE_READERF_ERROR) throw runtime_error("decoding error");
        if(!sm) continue;
        if(!n)begin=stamp;
        if(llabs(stamp-begin-frame_time(n))>15) {
            fprintf(stderr,"Frame %d: got %lld expected %lld\n",n,stamp-begin,frame_time(n));
            throw runtime_error("timing error");
        }
        last=stamp;
        if(test){
            testCard(rgb.data(),n);
            makeNV12(rgb.data(),expected.data());
            ComPtr<IMFMediaBuffer> buf;
            HR(sm->ConvertToContiguousBuffer(&buf));
            BYTE *p;DWORD len;
            HR(buf->Lock(&p,nullptr,&len));
            if(len<Capacity) throw runtime_error("short decode");
            for(size_t q=0;q<Capacity;q++){int d=expected[q]-p[q+(q>=W*H?len*2/3-W*H:0)];err+=d*d;}
            HR(buf->Unlock());
        }
        ++n;
    }
    printf("Decoded %d frames, %.2f s, %llu bytes\n",n,(last-begin+frame_time(n)-frame_time(n-1))/1e7,(unsigned long long)fs::file_size(out));
    if(n!=Frames) throw runtime_error("Frame count mismatch");
    if(test){ double psnr=10*log10((double)255*255*n*Capacity/std::max(err,1e-5)); printf("YUV PSNR %.2f dB\n",psnr);if(psnr<31) throw runtime_error("decode PSNR failed");}
}
int wmain(int argc,wchar_t **argv){
    if(argc<3){fprintf(stderr,"film26.exe input.rgb|--test|--check output.mp4 [kilobits per second, default 16000]\n");return 2;}
    int code=0;
    try{
       bool test=wstring(argv[1])==L"--test",check=wstring(argv[1])==L"--check";
       fs::path src(argv[1]),out=fs::absolute(argv[2]);
       if(!check && !test && fs::file_size(src)!=(size_t)Bytes*Frames) throw runtime_error("Unexpected RGB size; expected 1105920000 bytes");
       if(!check && fs::exists(out)) throw runtime_error("output file already exists");
       HR(CoInitializeEx(nullptr,COINIT_MULTITHREADED));HR(MFStartup(MF_VERSION));
       if(!check)encode(src,out,test,argc>3?_wtoi(argv[3])*1000:16000000);
       verify(out,test);
       MFShutdown();CoUninitialize();
    }catch(const exception &e){fprintf(stderr,"%s\n",e.what());code=1;}
    return code;
}
