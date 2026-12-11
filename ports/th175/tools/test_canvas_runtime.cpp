// Real renderer checks of the native-derived deferred transparent clear queue.
#include "probe_canvas.hpp"
#include <iostream>
#include <cmath>
static void check(bool ok,const char *message){if(!ok)throw std::runtime_error(message);}
static std::shared_ptr<ProbeSDL::Image> target(ProbeSDL &sdl,int w,int h){
    std::string text="RenderTarget\nwidth="+std::to_string(w)+"\nheight="+std::to_string(h)+"\n";
    return sdl.image(std::vector<char>(text.begin(),text.end()));
}
static void fill(ProbeSDL &sdl,const std::shared_ptr<ProbeSDL::Image> &image,Uint8 value){
    check(SDL_SetRenderTarget(sdl.renderer(),image->frames[0]),"set target");sdl.clear(value,31,79,255);
}
static size_t verify(ProbeSDL &sdl,const std::shared_ptr<ProbeSDL::Image> &image,Uint8 value,bool clear){
    check(SDL_SetRenderTarget(sdl.renderer(),image->frames[0]),"read target");
    SDL_Surface *raw=SDL_RenderReadPixels(sdl.renderer(),nullptr);check(raw,"read pixels");
    std::unique_ptr<SDL_Surface,void(*)(SDL_Surface*)> pixels(raw,SDL_DestroySurface);
    for(int y=0;y<image->height;++y)for(int x=0;x<image->width;++x){
        Uint8 r,g,b,a;check(SDL_ReadSurfacePixel(raw,x,y,&r,&g,&b,&a),"pixel format");
        check(clear ? (r==0 && g==0 && b==0 && a==0) : (r==value && g==31 && b==79 && a==255),"clear pixels/order mismatch");
    }
    return (size_t)image->width*image->height;
}
using Pixels=std::vector<unsigned char>;
static Pixels read_pixels(ProbeSDL &sdl,const std::shared_ptr<ProbeSDL::Image> &image){
    check(SDL_SetRenderTarget(sdl.renderer(),image->frames[0]),"read plot target");SDL_Surface *raw=SDL_RenderReadPixels(sdl.renderer(),nullptr);check(raw,"read plot pixels");
    std::unique_ptr<SDL_Surface,void(*)(SDL_Surface*)> surface(raw,SDL_DestroySurface);Pixels pixels((size_t)image->width*image->height*4);
    for(int y=0;y<image->height;++y)for(int x=0;x<image->width;++x){size_t i=((size_t)y*image->width+x)*4;check(SDL_ReadSurfacePixel(raw,x,y,&pixels[i],&pixels[i+1],&pixels[i+2],&pixels[i+3]),"read plot pixel");}
    return pixels;
}
static size_t plot_checks(ProbeSDL &sdl){
    probe_canvas::Engine engine;engine.screen_width=32;engine.screen_height=24;auto c=std::make_shared<probe_canvas::Canvas>(64);auto output=target(sdl,32,24),copy=target(sdl,32,24);c->target=output;
    std::shared_ptr<ProbeSDL::Image> dot=sdl.rgba(1,1,Pixels(4,255));size_t compared=0;
    auto compare=[&](const Pixels &actual,const Pixels &expected,int tolerance){check(actual.size()==expected.size(),"plot result size");for(size_t i=0;i<actual.size();++i){if(std::abs((int)actual[i]-(int)expected[i])>tolerance)throw std::runtime_error("canvas GPU pixel mismatch channel="+std::to_string(i)+" actual="+std::to_string(actual[i])+" expected="+std::to_string(expected[i]));}compared+=actual.size()/4;};
    c->clear();auto &red=c->plot(dot);red.transform.scale(8,6);red.transform.translate={{3,4}};red.color={{1,0,0,1}};red.blend=0;
    auto &green=c->plot(dot);green.transform.scale(9,7);green.transform.translate={{20,5}};green.color={{0,1,0,1}};green.blend=0;
    engine.publish(c);engine.flush(sdl);Pixels expected(32*24*4,0);
    for(int y=0;y<24;++y)for(int x=0;x<32;++x){size_t i=(y*32+x)*4;if(x>=3 && x<11 && y>=4 && y<10){expected[i]=expected[i+3]=255;}if(x>=20 && x<29 && y>=5 && y<12){expected[i+1]=expected[i+3]=255;}}
    compare(read_pixels(sdl,output),expected,0);
    // A previously rendered target is a source; check SDL and GL agree on top/bottom.
    auto other=std::make_shared<probe_canvas::Canvas>(16);other->target=copy;other->clear();other->plot(output).blend=0;engine.publish(other);engine.flush(sdl);compare(read_pixels(sdl,copy),expected,0);
    // Asymmetric static texels catch both source and destination orientation errors.
    Pixels pattern(4*3*4);for(int y=0;y<3;++y)for(int x=0;x<4;++x){size_t i=(y*4+x)*4;pattern[i]=x*60;pattern[i+1]=y*90;pattern[i+2]=19;pattern[i+3]=255;}
    auto image=std::shared_ptr<ProbeSDL::Image>(sdl.rgba(4,3,pattern));c->clear();auto &sample=c->plot(image);sample.blend=0;sample.transform.translate={{7,8}};c->filter=1;engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<3;++y)for(int x=0;x<4;++x)for(int k=0;k<4;++k)expected[((y+8)*32+x+7)*4+k]=pattern[(y*4+x)*4+k];compare(read_pixels(sdl,output),expected,0);
    c->clear();auto &rotation=c->plot(image);rotation.blend=0;rotation.transform.rotate(1.5707963268f);rotation.transform.translate={{10,10}};engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=6;y<10;++y)for(int x=10;x<13;++x)for(int k=0;k<4;++k)expected[(y*32+x)*4+k]=pattern[((x-10)*4+9-y)*4+k];compare(read_pixels(sdl,output),expected,0);
    // Sprite atlas region and default pivot, independent of image dimensions.
    c->clear();auto &sprite=c->plot(image);sprite.sprite=true;sprite.sprite_rect={{1,1,2,2,1,1}};sprite.blend=0;sprite.transform.translate={{8,9}};
    engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<2;++y)for(int x=0;x<2;++x)for(int k=0;k<4;++k)expected[((y+8)*32+x+7)*4+k]=pattern[((y+1)*4+x+1)*4+k];compare(read_pixels(sdl,output),expected,0);
    c->clear();auto &pivot=c->plot(image);pivot.sprite=true;pivot.sprite_rect={{1,1,2,2,1,1}};pivot.blend=0;pivot.transform.centered=true;pivot.transform.center={{1,1}};pivot.transform.scale(2,3);pivot.transform.translate={{8,9}};
    engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<6;++y)for(int x=0;x<4;++x)for(int k=0;k<4;++k)expected[((y+3)*32+x+4)*4+k]=pattern[((y/3+1)*4+x/2+1)*4+k];compare(read_pixels(sdl,output),expected,0);
    // Native Sprite clipping resets its default pivot and clamps only width.
    c->clear();auto &sprite_clip=c->plot(image);sprite_clip.sprite=true;sprite_clip.sprite_rect={{1,1,2,2,1,1}};sprite_clip.blend=0;sprite_clip.transform.clipped=true;sprite_clip.transform.clip={{0,0,3,1}};sprite_clip.transform.translate={{8,9}};
    engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int x=0;x<2;++x)for(int k=0;k<4;++k)expected[(9*32+x+8)*4+k]=pattern[(4+x+1)*4+k];compare(read_pixels(sdl,output),expected,0);
    // Verify clipping and pivot -> scale-before -> rotate -> scale-after -> translate.
    c->clear();auto &clip=c->plot(image);clip.blend=0;clip.transform.clipped=true;clip.transform.clip={{1,1,2,2}};clip.transform.centered=true;clip.transform.center={{1,1}};clip.transform.scale(2,3);clip.transform.rotate(0);clip.transform.scale(1,1);clip.transform.translate={{8,9}};
    engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<6;++y)for(int x=0;x<4;++x)for(int k=0;k<4;++k)expected[((y+6)*32+x+6)*4+k]=pattern[((y/3+1)*4+x/2+1)*4+k];compare(read_pixels(sdl,output),expected,0);
    // Full color and alpha reference for all six native blend modes. Native alpha
    // factors are ONE, ONE even when RGB is copy, multiply or reverse subtract.
    auto rgba=std::shared_ptr<ProbeSDL::Image>(sdl.rgba(1,1,Pixels{128,64,32,128}));
    for(int mode=0;mode<6;++mode){SDL_SetRenderTarget(sdl.renderer(),output->frames[0]);sdl.clear(51,102,153,64);auto &draw=c->plot(rgba);draw.blend=mode;draw.transform.scale(32,24);engine.publish(c);engine.flush(sdl);
        expected.assign(32*24*4,0);const int source[3]={128,64,32},dest[3]={51,102,153};int result[4];
        for(int k=0;k<3;++k){double s=source[k]/255.0,d=dest[k]/255.0,a=128.0/255.0,v=mode==0?s:mode==1?s*a+d*(1-a):mode==2?s*a+d:mode==3?d-s*a:mode==4?s*d:s*d+d;result[k]=(int)std::lround(std::min(1.0,std::max(0.0,v))*255);}
        result[3]=192;for(size_t i=0;i<expected.size();++i)expected[i]=result[i%4];compare(read_pixels(sdl,output),expected,1);
    }
    // Constants and source pixels remain live until the draw, including changes
    // after publish. The shader program and texture survive caller reference drops.
    std::shared_ptr<ProbeGL::Shader> shader=sdl.gl().compile("#version 330\nin vec2 input_texcord;in vec4 input_color;out vec4 result;layout(std140) uniform C{vec4 tint;};uniform sampler2D image;void main(){result=texture(image,input_texcord)*input_color*tint;}");
    c->clear();auto &custom=c->plot(dot);custom.shader=shader;custom.blend=0;custom.transform.scale(32,24);engine.publish(c);for(float value:{0.5f,1.0f,0.25f,0.5f})shader->push(value);
    std::weak_ptr<ProbeGL::Shader> program=shader;std::weak_ptr<ProbeSDL::Image> lease=dot;shader.reset();dot.reset();engine.flush(sdl);check(!program.expired(),"queued shader lost");expected.assign(32*24*4,0);for(size_t i=0;i<expected.size();++i)expected[i]=(i%4==0 || i%4==3)?128:i%4==1?255:64;compare(read_pixels(sdl,output),expected,1);
    // Raw GL state has no SDL cache to hide blend-factor/equation leaks.
    using Get=void(*)(GLenum,GLint*);using Factors=void(*)(GLenum,GLenum,GLenum,GLenum);using Equation=void(*)(GLenum,GLenum);
    auto get=(Get)SDL_GL_GetProcAddress("glGetIntegerv");auto factors=(Factors)SDL_GL_GetProcAddress("glBlendFuncSeparate");auto equation=(Equation)SDL_GL_GetProcAddress("glBlendEquationSeparate");check(get && factors && equation,"GL state functions");
    const GLenum names[6]={GL_BLEND_SRC_RGB,GL_BLEND_DST_RGB,GL_BLEND_SRC_ALPHA,GL_BLEND_DST_ALPHA,GL_BLEND_EQUATION_RGB,GL_BLEND_EQUATION_ALPHA};GLint saved[6],special[6],actual[6];
    SDL_FlushRenderer(sdl.renderer());for(int i=0;i<6;++i)get(names[i],&saved[i]);factors(GL_DST_COLOR,GL_SRC_COLOR,GL_ZERO,GL_DST_ALPHA);equation(GL_MAX,GL_FUNC_REVERSE_SUBTRACT);for(int i=0;i<6;++i)get(names[i],&special[i]);
    auto quad=probe_canvas::geometry(4,3,probe_canvas::Transform(),32,24);sdl.gl().draw(*program.lock(),image->frames[0],output->frames[0],32,24,quad,{{1,1,1,1}},1,1);
    for(int i=0;i<6;++i){get(names[i],&actual[i]);check(actual[i]==special[i],"GL blend state leaked");}factors(saved[0],saved[1],saved[2],saved[3]);equation(saved[4],saved[5]);
    // A consumed source remains leased until the next frame boundary.
    rgba.reset();check(!lease.expired(),"source released before retire boundary");engine.flush(sdl);check(lease.expired(),"source lease retained after next boundary");
    // Linear filtering is verified against texel-center interpolation with clamp.
    c->filter=2;c->clear();auto &linear=c->plot(image);linear.blend=0;linear.transform.scale(8,8);engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<24;++y)for(int x=0;x<32;++x){size_t i=(y*32+x)*4;expected[i]=(unsigned char)std::lround(std::max(0.0,std::min(3.0,(x+0.5)/8-0.5))*60);expected[i+1]=(unsigned char)std::lround(std::max(0.0,std::min(2.0,(y+0.5)/8-0.5))*90);expected[i+2]=19;expected[i+3]=255;}compare(read_pixels(sdl,output),expected,1);
    // Null per-command shader selects the currently bound default, rather than a
    // shader copied at enqueue time. Its constants are also read at the boundary.
    engine.default_shader=program.lock();check((bool)engine.default_shader,"default shader lease");c->filter=1;c->clear();auto &fallback=c->plot(image);fallback.blend=0;fallback.transform.scale(8,8);engine.publish(c);
    engine.default_shader->clear();for(float value:{0.25f,0.5f,1.0f,1.0f})engine.default_shader->push(value);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<24;++y)for(int x=0;x<32;++x){size_t i=(y*32+x)*4;expected[i]=(unsigned char)std::lround((x/8)*60*0.25);expected[i+1]=(unsigned char)std::lround((y/8)*90*0.5);expected[i+2]=19;expected[i+3]=255;}compare(read_pixels(sdl,output),expected,1);
    engine.default_shader.reset();c->filter=1;
    for(int pass=0;pass<2;pass++){
        c->clear();if(pass==0)c->origin(3,-2);auto &draw=c->plot(image);draw.transform.translate={{7,8}};draw.blend=0;engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
        int ox=pass==0?4:7,oy=pass==0?10:8;
        for(int y=0;y<3;y++)for(int x=0;x<4;x++)for(int k=0;k<4;k++)expected[((y+oy)*32+x+ox)*4+k]=pattern[(y*4+x)*4+k];compare(read_pixels(sdl,output),expected,0);
    }
    std::vector<std::shared_ptr<ProbeSDL::Image>> colors;
    for(int i=0;i<4;i++){Pixels rgba(4,0);rgba[i]=(unsigned char)(19+i*20);colors.push_back(sdl.rgba(1,1,rgba));}
    for(int inputs:{2,4}){
        std::string source=inputs==2?
            "#version 330\nuniform sampler2D SPIRV_Cross_Combinedtex1s1;uniform sampler2D SPIRV_Cross_Combinedtex0s0;in vec2 input_texcord;out vec4 result;void main(){result=vec4(texture(SPIRV_Cross_Combinedtex0s0,input_texcord).r,texture(SPIRV_Cross_Combinedtex1s1,input_texcord).g,0,1);}":
            "#version 330\nuniform sampler2D SPIRV_Cross_Combinedtex3s3;uniform sampler2D SPIRV_Cross_Combinedtex1s1;uniform sampler2D SPIRV_Cross_Combinedtex2s2;uniform sampler2D SPIRV_Cross_Combinedtex0s0;in vec2 input_texcord;out vec4 result;void main(){result=vec4(texture(SPIRV_Cross_Combinedtex0s0,input_texcord).r,texture(SPIRV_Cross_Combinedtex1s1,input_texcord).g,texture(SPIRV_Cross_Combinedtex2s2,input_texcord).b,texture(SPIRV_Cross_Combinedtex3s3,input_texcord).a);}";
        c->clear();auto &draw=c->plot(colors[0]);for(int i=1;i<inputs;i++)draw.extra.push_back(colors[i]);draw.shader=sdl.gl().compile(source);draw.blend=0;draw.transform.scale(32,24);engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
        for(size_t i=0;i<expected.size();i++)expected[i]=i%4==0?19:i%4==1?39:i%4==2?(inputs==4?59:0):(inputs==4?79:255);compare(read_pixels(sdl,output),expected,0);
    }
    // Text is a live object reference, including updates after publish.
    auto text=std::make_shared<probe_canvas::TextResource>();text->image=colors[0];
    engine.font_shader=sdl.gl().compile("#version 330\nuniform sampler2D image;in vec2 input_texcord;out vec4 result;void main(){result=texture(image,input_texcord);}");
    c->clear();auto &text_draw=c->append(probe_canvas::Canvas::Draw);text_draw.text=text;text_draw.blend=0;text_draw.transform.translate={{10,11}};engine.publish(c);
    text->image=image;text->origin_x=-2;text->origin_y=-3;text.reset();engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<3;y++)for(int x=0;x<4;x++)for(int k=0;k<4;k++)expected[((y+8)*32+x+8)*4+k]=pattern[(y*4+x)*4+k];compare(read_pixels(sdl,output),expected,0);
    // Smaller targets keep pixel coordinates; they must not shrink the scene.
    auto small=target(sdl,16,12);auto small_canvas=std::make_shared<probe_canvas::Canvas>(8);small_canvas->target=small;small_canvas->filter=1;
    small_canvas->clear();auto &small_draw=small_canvas->plot(image);small_draw.blend=0;small_draw.transform.translate={{7,8}};engine.publish(small_canvas);engine.flush(sdl);
    expected.assign(16*12*4,0);for(int y=0;y<3;y++)for(int x=0;x<4;x++)for(int k=0;k<4;k++)expected[((y+8)*16+x+7)*4+k]=pattern[(y*4+x)*4+k];compare(read_pixels(sdl,small),expected,0);
    // Embedded font shader coverage and tint, including transparent mask edges.
    engine.font_shader.reset();Pixels mask;for(int coverage:{0,64,128,192,255}){mask.push_back(coverage);mask.push_back(0);mask.push_back(0);mask.push_back(255);}
    auto glyph=std::make_shared<probe_canvas::TextResource>();glyph->image=sdl.rgba(5,1,mask);
    c->clear();auto &font=c->append(probe_canvas::Canvas::Draw);font.text=glyph;font.blend=0;font.color={{0.9f,0.6f,0.1f,0.8f}};engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int x=0;x<5;x++){expected[x*4]=230;expected[x*4+1]=153;expected[x*4+2]=26;float a=std::min(1.0f,(mask[x*4]/255.0f-0.5f)*3.5f+0.5f)*0.8f;expected[x*4+3]=(unsigned char)std::lround(std::max(0.0f,a)*255);}compare(read_pixels(sdl,output),expected,1);
    c->clear();auto &colored_font=c->append(probe_canvas::Canvas::Draw);colored_font.text=glyph;colored_font.blend=0;colored_font.color={{0.9f,0.6f,0.1f,0.8f}};engine.publish(c);
    // A run colour (\C) with no negative component replaces the box colour; alpha stays the box's (0f374440, notes/07).
    glyph->tint={{0.5f,0,1}};engine.flush(sdl);expected.assign(32*24*4,0);
    for(int x=0;x<5;x++){expected[x*4]=128;expected[x*4+1]=0;expected[x*4+2]=255;float a=std::min(1.0f,(mask[x*4]/255.0f-0.5f)*3.5f+0.5f)*0.8f;expected[x*4+3]=(unsigned char)std::lround(std::max(0.0f,a)*255);}compare(read_pixels(sdl,output),expected,1);
    // Presentation scales the complete logical scene into a resized window;
    // unlike offscreen targets, its viewport follows the real output buffer.
#ifdef __EMSCRIPTEN__
    EM_ASM({Module['canvas'].style.setProperty('width','16px','important');Module['canvas'].style.setProperty('height','12px','important');});
#endif
    sdl.client_size(16,12);auto window_dot=std::shared_ptr<ProbeSDL::Image>(sdl.rgba(1,1,Pixels(4,255)));auto window=std::make_shared<probe_canvas::Canvas>(8);window->clear();
    auto &left=window->plot(window_dot);left.blend=0;left.color={{1,0,0,1}};left.transform.scale(16,24);
    auto &right=window->plot(window_dot);right.blend=0;right.color={{0,1,0,1}};right.transform.scale(16,24);right.transform.translate={{16,0}};
    engine.publish(window);engine.flush(sdl);SDL_SetRenderTarget(sdl.renderer(),nullptr);
    auto window_image=std::make_shared<ProbeSDL::Image>();window_image->width=16;window_image->height=12;window_image->frames.push_back(nullptr);
    expected.assign(16*12*4,0);for(int y=0;y<12;y++)for(int x=0;x<16;x++){size_t i=(y*16+x)*4;expected[i+(x<8?0:1)]=255;expected[i+3]=255;}
    compare(read_pixels(sdl,window_image),expected,0);
    // Tile layers retain their map/texture leases, read live cells at rendering,
    // and implement the native layer-specific culling/scale/color behavior.
    auto map=std::make_shared<probe_tilemap::State>();map->cols=3;map->rows=2;map->grid=4;map->layers={{0,1,65535,1,0,1}};
    for(int i=0;i<2;++i){probe_tilemap::Chip chip;chip.sprite.rect={{0,0,4,4,0,0}};map->chips.emplace(i,chip);}
    // A chip Sprite's first draw has no area: Layer.Draw prepares each cell's chip, then
    // draws it, and prepare copies the geometry of the chip's previous prepare. So the
    // first cell that uses a chip paints nothing and later cells, even in the same pass,
    // are whole: here only row 1 (chips 1, 0, 1).
    {auto first=std::make_shared<probe_canvas::TileLayer>();first->map=map;first->images=std::make_shared<probe_canvas::TileImages>();
     (*first->images)[0]=sdl.rgba(1,1,Pixels{255,0,0,255});(*first->images)[1]=sdl.rgba(1,1,Pixels{0,255,0,255});first->index=0;
     c->clear();c->append(probe_canvas::Canvas::Draw).tiles=first;engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
     for(int y=4;y<8;++y)for(int x=0;x<12;++x){int id=map->layers[0][3+x/4];size_t at=(y*32+x)*4;expected[at+id]=255;expected[at+3]=255;}
     compare(read_pixels(sdl,output),expected,0);
     for(auto &chip:map->chips)if(!*chip.second.sprite.prepared)throw std::runtime_error("layer draw did not prepare its chips");}
    auto tile_images=std::make_shared<probe_canvas::TileImages>();(*tile_images)[0]=sdl.rgba(1,1,Pixels{255,0,0,255});(*tile_images)[1]=sdl.rgba(1,1,Pixels{0,255,0,255});
    auto tile_layer=std::make_shared<probe_canvas::TileLayer>();tile_layer->map=map;tile_layer->images=tile_images;tile_layer->index=0;
    c->clear();auto &tiles=c->append(probe_canvas::Canvas::Draw);tiles.tiles=tile_layer;tiles.transform.clipped=true;tiles.transform.clip={{2,1,9,7}};
    engine.publish(c);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=0;y<24;++y)for(int x=0;x<32;++x){int xx=x+2,yy=y+1;if(xx>=12||yy>=8)continue;int id=map->layers[0][(yy/4)*3+xx/4];if(id==65535)continue;size_t at=(y*32+x)*4;expected[at+id]=255;expected[at+3]=255;}
    compare(read_pixels(sdl,output),expected,0);
    c->clear();auto &scaled_tiles=c->append(probe_canvas::Canvas::Draw);scaled_tiles.tiles=tile_layer;scaled_tiles.transform.translate={{3,5}};scaled_tiles.transform.scale(2,2);scaled_tiles.transform.centered=true;scaled_tiles.transform.center={{91,82}};scaled_tiles.transform.rotate(1.0f);scaled_tiles.blend=0;scaled_tiles.color={{0.5f,0.5f,1,0.1f}};
    engine.publish(c);map->put(0,0,0,1);engine.flush(sdl);expected.assign(32*24*4,0);
    for(int y=5;y<21;++y)for(int x=3;x<27;++x){int id=map->layers[0][((y-5)/8)*3+(x-3)/8];if(id==65535)continue;size_t at=(y*32+x)*4;expected[at+id]=128;expected[at+3]=255;}
    compare(read_pixels(sdl,output),expected,1);
    c->clear();c->append(probe_canvas::Canvas::Draw).tiles=tile_layer;engine.publish(c);map->destroyed=true;engine.flush(sdl);expected.assign(32*24*4,0);compare(read_pixels(sdl,output),expected,0);
    std::cout<<"CANVAS_PLOT_GPU cases=29 pixels="<<compared<<" geometry=verified blends=6 alpha=ONE_plus_ONE target_source_orientation=verified deferred_constants=verified blend_state=restored linear_filter=verified default_shader=verified origin=verified textures=4 live_text=verified small_target=verified font_coverage=verified window_resize=verified sprite_region_pivot_clipping=verified uniform_text_color=verified tile_layers=verified\n";return compared;
}

int main(){try{
    ProbeSDL sdl;sdl.init(false);probe_canvas::Engine engine;
    auto a=target(sdl,31,17),b=target(sdl,19,23);auto c=std::make_shared<probe_canvas::Canvas>(8);c->target=a;
    size_t pixels=0;fill(sdl,a,203);fill(sdl,b,117);
    c->clear();pixels+=verify(sdl,a,203,false); // Enqueue is not an immediate clear.
    c->target=b;engine.publish(c);pixels+=verify(sdl,b,117,false); // Neither is publish.
    SDL_SetRenderTarget(sdl.renderer(),a->frames[0]);SDL_SetRenderDrawColorFloat(sdl.renderer(),0.321f,0.123f,0.789f,0.456f);
    engine.flush(sdl);check(SDL_GetRenderTarget(sdl.renderer())==a->frames[0],"target state leaked");
    float r,g,blue,alpha;SDL_GetRenderDrawColorFloat(sdl.renderer(),&r,&g,&blue,&alpha);check(std::fabs(r-0.321f)<1e-6f && std::fabs(g-0.123f)<1e-6f && std::fabs(blue-0.789f)<1e-6f && std::fabs(alpha-0.456f)<1e-6f,"draw color state leaked");
    pixels+=verify(sdl,a,203,false);pixels+=verify(sdl,b,0,true);
    // Target is live canvas state, even if changed after publish.
    fill(sdl,a,203);fill(sdl,b,117);c->clear();engine.publish(c);c->target=a;engine.flush(sdl);
    pixels+=verify(sdl,a,0,true);pixels+=verify(sdl,b,117,false);
    // Native duplicate publish overwrites the canvas range: an empty second publish
    // hides its previously published clear. A snapshot-per-publish model is wrong.
    fill(sdl,a,203);c->clear();engine.publish(c);engine.publish(c);engine.flush(sdl);pixels+=verify(sdl,a,203,false);
    // Pending composition ownership keeps canvas AND target alive after script GC.
    std::weak_ptr<probe_canvas::Canvas> weak=c;c->clear();engine.publish(c);c.reset();check(!weak.expired(),"pending canvas lost");
    engine.flush(sdl);check(weak.expired(),"consumed canvas retained");pixels+=verify(sdl,a,0,true);
    engine.flush(sdl);check(engine.pending()==0,"empty flush changed queue");
    // Clear window and restore a previously selected target, then draw through SDL.
    auto window=std::make_shared<probe_canvas::Canvas>(4);window->clear();engine.publish(window);engine.flush(sdl);
    SDL_SetRenderTarget(sdl.renderer(),nullptr);sdl.clear(20,30,40,255);auto dot=sdl.dot();SDL_SetTextureColorMod(dot,210,60,40);sdl.draw(dot,20,30,80,50);SDL_DestroyTexture(dot);sdl.verify_test_pixels();
    plot_checks(sdl);
    std::cout<<"CANVAS_GPU pixels="<<pixels<<" clear=RGBA_zero deferred=true late_target=true duplicate_publish=true ownership=true SDL_state=verified\n";
    return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<"\n";return 1;}}
