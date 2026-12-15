// Compare original snapshot metrics/LUT and SDL texture readback for real glyphs.
#include "probe_text.hpp"
#include "probe_sdl.hpp"
#include <fstream>
#include <iostream>
#include <sstream>
static void require(bool value,const char *message){if(!value)throw std::runtime_error(message);}
static std::vector<char> bytes(const std::string &path){std::ifstream f(path,std::ios::binary);if(!f)throw std::runtime_error("cannot open fixture "+path);return {(std::istreambuf_iterator<char>(f)),std::istreambuf_iterator<char>()};}
static void readback(ProbeSDL &sdl,const probe_text::Bitmap &bitmap,const std::string &path){
    auto image=sdl.rgba(bitmap.texture_width,bitmap.texture_height,bitmap.rgba);
    SDL_Renderer *r=sdl.renderer();SDL_Texture *old=SDL_GetRenderTarget(r);
    SDL_Texture *target=SDL_CreateTexture(r,SDL_PIXELFORMAT_RGBA32,SDL_TEXTUREACCESS_TARGET,bitmap.texture_width,bitmap.texture_height);
    require(target && SDL_SetRenderTarget(r,target),"text readback target");
    require(SDL_SetTextureBlendMode(image->frames[0],SDL_BLENDMODE_NONE),"text blend mode");
    require(SDL_RenderTexture(r,image->frames[0],nullptr,nullptr),"text draw");
    SDL_Surface *surface=SDL_RenderReadPixels(r,nullptr);require(surface,"text readback");
    SDL_Surface *rgba=SDL_ConvertSurface(surface,SDL_PIXELFORMAT_RGBA32);SDL_DestroySurface(surface);require(rgba,"text RGBA conversion");
    for(int y=0;y<bitmap.texture_height;++y)require(std::memcmp((char*)rgba->pixels+y*rgba->pitch,bitmap.rgba.data()+(size_t)y*bitmap.texture_width*4,bitmap.texture_width*4)==0,"SDL text pixels differ from glyph bitmap");
    require(SDL_SavePNG(rgba,path.c_str()),"text PNG output");SDL_DestroySurface(rgba);
    require(SDL_SetRenderTarget(r,old),"text target restore");SDL_DestroyTexture(target);
}
int main(int argc,char **argv){
    try{
        if(argc!=5)throw std::runtime_error("usage: test_text_runtime fonts.tsv snapshot_dir output_dir font_border.frag");
        probe_text::Fonts fonts;std::ifstream table(argv[1]);std::string line;unsigned faces=0;
        while(std::getline(table,line)){size_t tab=line.find('\t');require(tab!=std::string::npos,"font table row");fonts.add(line.substr(0,tab),bytes(line.substr(tab+1)));++faces;}
        require(faces==9,"expected nine original font files");
        auto lut=bytes(std::string(argv[2])+"/coverage.bin");require(lut.size()==256,"coverage fixture size");
        for(int i=0;i<256;++i)require(probe_text::coverage(i)==(unsigned char)lut[i],"coverage LUT differs from native snapshot");
        std::ifstream runs(std::string(argv[2])+"/runs.tsv");unsigned layouts=0;
        while(std::getline(runs,line)){
            std::istringstream row(line);probe_text::Options o;o.face="_default";float width,height,x,y;std::string text;
            row>>o.size>>o.weight>>o.margin>>o.h_align>>width>>height>>x>>y>>text;require(!row.fail(),"layout fixture row");
            auto b=fonts.render(text,o);require(b.width==width && b.height==height && b.glyphs.size()==1,"native button dimensions differ");
            require(b.glyphs[0].x==x && b.glyphs[0].y==y,"native button alignment differs");++layouts;
        }
        require(layouts==6,"expected six native button runs");
        ProbeSDL sdl;sdl.init(false);unsigned bitmaps=0;size_t pixels=0;
        auto shader_bytes=bytes(argv[4]);auto shader=sdl.gl().compile(std::string(shader_bytes.begin(),shader_bytes.end()));
        probe_text::Options o;o.face="genn_no_mincho-bold";o.size=32;o.margin=5;
        auto base=fonts.render("東方剛欲異聞\nLinux SDL3",o);require(base.width>100 && base.height>=64,"Japanese multiline dimensions");
        for(int kind=0;kind<4;++kind){
            o.h_align=kind==1?1:kind==2?2:0;o.char_spacing=kind==3?-1:0;o.line_spacing=kind==3?7:0;o.weight=kind==3?900:400;
            auto b=fonts.render("東方剛欲異聞\nLinux SDL3",o);require(!b.rgba.empty() && b.glyphs.size()==16,"Japanese text glyph count");
            size_t ink=0;for(size_t i=0;i<b.rgba.size();i+=4)ink+=b.rgba[i]!=0;require(ink>1000,"Japanese glyphs have no coverage");
            readback(sdl,b,std::string(argv[3])+"/japanese-"+std::to_string(kind)+".png");pixels+=(size_t)b.texture_width*b.texture_height;++bitmaps;
            if(kind==1)require(b.glyphs[0].x<0,"center alignment anchor");
            if(kind==2)require(b.glyphs[0].x< -100,"right alignment anchor");
            if(kind==3)require(b.width==base.width-6 && b.height==base.height+14,"spacing/line spacing layout");
        }
        {   // Run builder 0f375460: \S/\W restyle the glyphs that follow, other \X[..] are
            // consumed, a '\' with no ']' is dropped; lines start at the textbox's own size.
            probe_text::Options big;big.face="genn_no_mincho-bold";big.size=32;
            probe_text::Options small=big;small.size=14;small.weight=700;
            auto sized=fonts.render("\\S[14]\\W[700]AB\\Q[1,2]",big),plain=fonts.render("AB",small);
            require(sized.width==plain.width && sized.glyphs.size()==2 && sized.texture_width==plain.texture_width,"\\S/\\W glyph advances differ from a textbox of that size");
            require(sized.height==32 && plain.height<32,"\\S changed the line's starting height");
            // Same glyph masks, moved down to the bottom of the taller line.
            int shift=sized.texture_height-plain.texture_height;require(shift==sized.height-plain.height,"\\S glyphs not bottom-aligned in the line");
            for(int y=0;y<sized.texture_height;++y)for(int x=0;x<sized.texture_width;++x){
                unsigned char a=sized.rgba[((size_t)y*sized.texture_width+x)*4],b=y<shift?0:plain.rgba[((size_t)(y-shift)*plain.texture_width+x)*4];
                require(a==b,"\\S/\\W glyph masks differ from a textbox of that size");}
            auto restyled=fonts.render("A\\S[14]B",big);require(restyled.glyphs[1].height<restyled.glyphs[0].height,"\\S applies from its position");
            auto open=fonts.render("\\S[14",big),text=fonts.render("S[14",big);require(open.rgba==text.rgba && open.width==text.width,"unterminated command keeps its text");
            auto newline=fonts.render("A\\n[B]",big);require(newline.glyphs.size()==4,"\\n before '[' is a newline");
        }
        size_t offset_pixels=0;unsigned offset_cases=0;
        auto sample=[](const probe_text::Bitmap &b,int x,int y)->unsigned char{
            x-=b.origin_x;y-=b.origin_y;
            return x<0||y<0||x>=b.texture_width||y>=b.texture_height?0:b.rgba[((size_t)y*b.texture_width+x)*4];
        };
        for(int align=0;align<3;align++)for(auto delta:std::vector<probe_text::CharacterOffset>{{1,2.5f},{-1.25f,-2.75f},{0,0},{5.5f,-7}}){
            probe_text::Options opts;opts.face="genn_no_mincho-bold";opts.size=32;opts.margin=5;opts.h_align=align;opts.v_align=align;
            auto plain=fonts.render("噴",opts);opts.set_character_offset("噴興",delta.x,delta.y);
            auto shifted=fonts.render("噴",opts);
            require(plain.width==shifted.width && plain.height==shifted.height && plain.glyphs[0].x==shifted.glyphs[0].x && plain.glyphs[0].y==shifted.glyphs[0].y,"offset changed logical layout");
            int dx=(int)std::floor(plain.glyphs[0].x+delta.x)-(int)std::floor(plain.glyphs[0].x);
            int dy=(int)std::floor(plain.glyphs[0].y+delta.y)-(int)std::floor(plain.glyphs[0].y);
            for(int y=-100;y<100;y++)for(int x=-100;x<100;x++)require(sample(plain,x-dx,y-dy)==sample(shifted,x,y),"offset glyph pixels are not an exact translated mask");
            auto unchanged=fonts.render("A",opts);opts.character_offsets.clear();auto original=fonts.render("A",opts);require(unchanged.rgba==original.rgba && unchanged.origin_x==original.origin_x && unchanged.origin_y==original.origin_y,"offset changed another character");
            readback(sdl,shifted,std::string(argv[3])+"/offset-"+std::to_string(offset_cases)+".png");offset_pixels+=(size_t)shifted.texture_width*shifted.texture_height;++offset_cases;
        }
        // Run a real game shader over the R8-compatible glyph texture.
        auto source=sdl.rgba(base.texture_width,base.texture_height,base.rgba);
        SDL_Texture *target=SDL_CreateTexture(sdl.renderer(),SDL_PIXELFORMAT_RGBA32,SDL_TEXTUREACCESS_TARGET,base.texture_width,base.texture_height);
        require(target,"font shader target");shader->push(1.0f/base.texture_width);shader->push(1.0f/base.texture_height);shader->push(1.5f);
        auto shaded=sdl.gl().render(*shader,source->frames[0],target,base.texture_width,base.texture_height,{{1,1,1,1}});SDL_DestroyTexture(target);
        size_t visible=0;for(size_t i=3;i<shaded.size();i+=4)visible+=shaded[i]!=0;
        require(visible>1000 && visible<(size_t)base.texture_width*base.texture_height && shaded[3]==0,"font shader output is blank, solid, or loses its transparent margin");
        // Debug preview on an opaque dark background, using the actual GPU result.
        std::vector<unsigned char> preview=shaded;
        for(size_t i=0;i<preview.size();i+=4){unsigned alpha=shaded[i+3];for(int c=0;c<3;++c)preview[i+c]=(shaded[i+c]*alpha+(24+c*4)*(255-alpha)+127)/255;preview[i+3]=255;}
        SDL_Surface *surface=SDL_CreateSurfaceFrom(base.texture_width,base.texture_height,SDL_PIXELFORMAT_RGBA32,preview.data(),base.texture_width*4);
        require(surface && SDL_SavePNG(surface,(std::string(argv[3])+"/japanese-preview.png").c_str()),"font shader preview");SDL_DestroySurface(surface);
        o=probe_text::Options();o.face="absent";auto fallback=fonts.render("12",o);o.face="_default";auto direct=fonts.render("12",o);require(fallback.rgba==direct.rgba,"default alias fallback");
        auto spaces=fonts.render("   ",o);require(spaces.width>0,"space advance missing");
        for(size_t i=0;i<spaces.rgba.size();i+=4)require(spaces.rgba[i]==0,"space draws ink");
        auto a=fonts.render("A",o);o.char_spacing=3;auto aa=fonts.render("AA",o);require(aa.width==2*a.width+3,"character spacing");
        o.char_spacing=0;auto trailing=fonts.render("A\n",o);require(trailing.height==a.height,"trailing newline adds an extra empty line");
        // Automatic wrapping (layout 0f375b10): break before the run that would take the
        // line's advances past the wrap width; trim also drops lines below the box height.
        {probe_text::Options w=o;auto two=fonts.render("AA\nAA",w);w.wordwrap=2;
            auto unbounded=fonts.render("AAAA",w);require(unbounded.height==a.height && unbounded.width==4*a.width,"wordwrap without a wrap width");
            w.wrap_width=2*a.width;auto wrapped=fonts.render("AAAA",w);
            require(wrapped.width==two.width && wrapped.height==two.height && wrapped.glyphs.size()==4,"wordwrap break lines");
            require(wrapped.glyphs[2].x==wrapped.glyphs[0].x && wrapped.glyphs[2].y==two.glyphs[2].y,"wordwrap break position");
            auto exact=fonts.render("AA",w);require(exact.height==a.height,"a line exactly as wide as the wrap width stays whole");
            w.wrap_width=2*a.width-1;auto split=fonts.render("AA",w);require(split.height==two.height,"wrap when the advances pass the width");
            w.char_spacing=3;w.wrap_width=2*a.width+3;auto spaced=fonts.render("AAA",w);
            require(spaced.width==2*a.width+6 && spaced.height==two.height,"a wrapped line keeps its trailing character spacing");
            w.char_spacing=0;w.wrap_width=a.width-1;bool refused=false;try{fonts.render("A",w);}catch(const std::exception&){refused=true;}
            require(refused,"a glyph wider than the wrap width is refused");
            w.wrap_width=2*a.width;w.wordwrap=1;auto loose=fonts.render("AAAAAA",w);require(loose.glyphs.size()==6,"trim without a box height wraps like break");
            w.box_height=a.height;auto trimmed=fonts.render("AAAAAA",w);
            require(trimmed.glyphs.size()==2 && trimmed.height==a.height && trimmed.width==2*a.width,"trim keeps the lines inside the box");
            w.box_height=a.height-1;auto none=fonts.render("AA",w);require(none.glyphs.empty() && none.rgba.empty(),"trim drops a first line taller than the box");}
        auto colored=fonts.render("\\C[255,0,0]A\\C[255,0,0]",o),plain=fonts.render("A",o);
        require(colored.rgba==plain.rgba && colored.width==plain.width && colored.height==plain.height,"color command changes glyph layout");
        require(colored.tint==std::array<float,3>{{1,0,0}} && plain.tint==std::array<float,3>{{-1,-1,-1}},"uniform text color/reset mismatch");   // -1: no \C, the textbox colour
        auto empty=fonts.render("",o);require(empty.rgba.empty() && empty.glyphs.empty(),"empty text placeholder texture");
        std::cout<<"TEXT_RUNTIME fonts="<<faces<<" native_lut=256 native_layouts="<<layouts<<" gpu_bitmaps="<<bitmaps<<" gpu_pixels="<<pixels<<" offset_cases="<<offset_cases<<" offset_gpu_pixels="<<offset_pixels<<" font_shader_visible="<<visible<<"\n";
        return 0;
    }catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}
}
