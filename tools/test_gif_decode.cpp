// Synthetic GIF89a fixtures and full local-asset decode checks (no game data embedded).
#include "probe_gif.hpp"
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>
#include <vector>
using Bytes=std::vector<char>;
static void byte(Bytes &out,int x){out.push_back((char)x);}
static void word(Bytes &out,int x){byte(out,x);byte(out,x>>8);}
static Bytes header(int w,int h) {
    Bytes out={'G','I','F','8','9','a'};word(out,w);word(out,h);byte(out,0x81);byte(out,0);byte(out,0);
    for(int c:{0,0,0,255,0,0,0,255,0,0,0,255})byte(out,c);return out;
}
static void frame(Bytes &out,int x,int y,int w,int h,const std::vector<int> &pixels,int dispose=1,int delay=1,bool interlace=false,bool local=false) {
    for(int c:{0x21,0xf9,4,(dispose<<2)|1})byte(out,c);word(out,delay);byte(out,0);byte(out,0);
    byte(out,0x2c);word(out,x);word(out,y);word(out,w);word(out,h);byte(out,(interlace?0x40:0)|(local?0x81:0));
    if(local)for(int c:{0,0,0,0,0,255,0,255,0,255,0,0})byte(out,c);
    byte(out,2);Bytes compressed;unsigned bits=0;int count=0;
    auto code=[&](int c){bits|=(unsigned)c<<count;count+=3;while(count>=8){byte(compressed,bits);bits>>=8;count-=8;}};
    for(int pixel:pixels){code(4);code(pixel);}code(5);if(count)byte(compressed,bits);
    byte(out,(int)compressed.size());out.insert(out.end(),compressed.begin(),compressed.end());byte(out,0);
}
static void check(const probe_gif::Frame &frame,int pixel,int r,int g,int b,int a) {
    const auto &p=frame.rgba;size_t i=(size_t)pixel*4;
    if(p.at(i)!=r || p.at(i+1)!=g || p.at(i+2)!=b || p.at(i+3)!=a)throw std::runtime_error("GIF pixel mismatch");
}
int main(int argc,char **argv) {
    try {
        Bytes data=header(3,1);frame(data,0,0,3,1,{1,1,1},1,5);frame(data,0,0,1,1,{2},3,2);
        frame(data,1,0,1,1,{3},2,3);frame(data,2,0,1,1,{2});byte(data,0x3b);
        auto image=probe_gif::decode(data);
        if(image.frames.size()!=4 || image.frames[0].delay_ms!=50 || image.frames[1].delay_ms!=20)throw std::runtime_error("GIF frame timing/count mismatch");
        // Native AnimationSet_GIF semantics: every frame stands alone at the canvas
        // origin (Left/Top and disposal ignored), uncovered pixels stay zero.
        check(image.frames[0],0,255,0,0,255);check(image.frames[0],2,255,0,0,255);
        check(image.frames[1],0,0,255,0,255);check(image.frames[1],1,0,0,0,0);
        check(image.frames[2],0,0,0,255,255);check(image.frames[2],1,0,0,0,0);
        check(image.frames[3],0,0,255,0,255);check(image.frames[3],2,0,0,0,0);
        // The transparent index keeps its palette colour with alpha 0.
        data=header(2,1);frame(data,0,0,2,1,{0,1});byte(data,0x3b);image=probe_gif::decode(data);
        check(image.frames[0],0,0,0,0,0);check(image.frames[0],1,255,0,0,255);
        data=header(1,4);frame(data,0,0,1,4,{1,2,3,1},1,1,true,true);byte(data,0x3b);image=probe_gif::decode(data);
        check(image.frames[0],0,0,0,255,255);check(image.frames[0],1,255,0,0,255);check(image.frames[0],2,0,255,0,255);
        bool rejected=false;try{probe_gif::decode(Bytes({'G','I','F','8','9','a'}));}catch(const std::exception&){rejected=true;}
        if(!rejected)throw std::runtime_error("truncated GIF accepted");
        size_t assets=0,frames=0;int maximum=0;
        if(argc==2) {
            std::ifstream list(argv[1]);if(!list)throw std::runtime_error("cannot open asset list");std::string path;
            while(std::getline(list,path)) {
                std::ifstream input(path,std::ios::binary);if(!input)throw std::runtime_error("cannot open GIF asset");
                Bytes bytes((std::istreambuf_iterator<char>(input)),{});auto decoded=probe_gif::decode(bytes);
                ++assets;frames+=decoded.frames.size();maximum=std::max(maximum,(int)decoded.frames.size());
            }
        }
        std::cout<<"GIF_CHECK synthetic=4 assets="<<assets<<" frames="<<frames<<" max_frames="<<maximum<<"\n";
        return 0;
    }catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}
}
