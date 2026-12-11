// Checks th175_fma (probe_gl_exact.hpp) against the GPU's own fma and the C library's.
// Runs a fragment shader on a surfaceless GLES 3.2 context (EGL, Mesa) over millions of
// operand triples and compares, bit for bit:
//   hw    precise fma(a, b, c)        what the desktop host's shaders get
//   soft  th175_fma(a, b, c)          what the browser's shaders get
//   cpu   fmaf with denormals flushed (inputs and result)
// and reports how often the plain a*b+c (left to the compiler) differs from fma, i.e.
// whether th175_x is needed at all.
//
//   g++ -O2 tools/test_gl_exact.cpp -lEGL -lGLESv2 -o work/test_gl_exact && work/test_gl_exact
//   work/test_gl_exact FILE.frag...   only compile these ESSL 3.00 shaders with the definitions
//                                     (tools/dxvk_shaders.py's *.webgl.frag)
#include "probe_gl_exact.hpp"
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl32.h>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <iterator>
#include <random>
#include <string>
#include <vector>

static float bits(uint32_t u){float f;std::memcpy(&f,&u,4);return f;}
static uint32_t ubits(float f){uint32_t u;std::memcpy(&u,&f,4);return u;}
static float ftz(float f){return std::fpclassify(f)==FP_SUBNORMAL?std::copysign(0.0f,f):f;}
static uint32_t expected(uint32_t a,uint32_t b,uint32_t c){
    float r=std::fmaf(ftz(bits(a)),ftz(bits(b)),ftz(bits(c)));
    if(std::isnan(r))return 0x7fc00000u;
    return ubits(ftz(r));
}
static bool same(uint32_t x,uint32_t y){
    bool nx=(x&0x7f800000u)==0x7f800000u && (x&0x7fffffu);bool ny=(y&0x7f800000u)==0x7f800000u && (y&0x7fffffu);
    return nx||ny?nx==ny:x==y;
}
static GLuint stage(GLenum type,const std::string &source,bool fatal=true){
    GLuint s=glCreateShader(type);const char *text=source.c_str();glShaderSource(s,1,&text,nullptr);glCompileShader(s);
    GLint ok;glGetShaderiv(s,GL_COMPILE_STATUS,&ok);
    if(!ok){char log[8192];glGetShaderInfoLog(s,sizeof log,nullptr,log);fprintf(stderr,"compile: %s\n",log);if(fatal)exit(2);return 0;}
    return s;
}
int main(int argc,char **argv){
    auto platform=(PFNEGLGETPLATFORMDISPLAYEXTPROC)eglGetProcAddress("eglGetPlatformDisplayEXT");
    EGLDisplay display=platform?platform(EGL_PLATFORM_SURFACELESS_MESA,EGL_DEFAULT_DISPLAY,nullptr):EGL_NO_DISPLAY;
    if(display==EGL_NO_DISPLAY || !eglInitialize(display,nullptr,nullptr)){fprintf(stderr,"no surfaceless EGL display\n");return 2;}
    eglBindAPI(EGL_OPENGL_ES_API);
    const EGLint want[]={EGL_RENDERABLE_TYPE,EGL_OPENGL_ES3_BIT,EGL_SURFACE_TYPE,0,EGL_NONE};EGLConfig config;EGLint count=0;
    if(!eglChooseConfig(display,want,&config,1,&count) || !count){fprintf(stderr,"no GLES 3 config\n");return 2;}
    const EGLint version[]={EGL_CONTEXT_MAJOR_VERSION,3,EGL_CONTEXT_MINOR_VERSION,2,EGL_NONE};
    EGLContext context=eglCreateContext(display,config,EGL_NO_CONTEXT,version);
    if(context==EGL_NO_CONTEXT || !eglMakeCurrent(display,EGL_NO_SURFACE,EGL_NO_SURFACE,context)){fprintf(stderr,"no GLES 3.2 context\n");return 2;}
    printf("GL %s / %s\n",glGetString(GL_VERSION),glGetString(GL_RENDERER));
    if(argc>1){
        int bad=0;
        // Compiled and linked with a vertex shader like the host's, and drawn once (Mesa
        // compiles for the GPU at link or first draw): the time each one takes.
        GLuint vs=stage(GL_VERTEX_SHADER,"#version 300 es\nprecision highp float;\nout vec4 input_color;out vec2 input_texcord;void main(){input_color=vec4(1);input_texcord=vec2(0);gl_Position=vec4(0,0,0,1);}\n");
        for(int i=1;i<argc;++i){std::ifstream in(argv[i]);std::string text((std::istreambuf_iterator<char>(in)),std::istreambuf_iterator<char>());
            auto begin=std::chrono::steady_clock::now();
            GLuint fs=stage(GL_FRAGMENT_SHADER,th175_exact::with_definitions(text),false);
            if(!fs){printf("FAIL %s\n",argv[i]);++bad;continue;}
            GLuint program=glCreateProgram();glAttachShader(program,vs);glAttachShader(program,fs);glLinkProgram(program);
            GLint linked;glGetProgramiv(program,GL_LINK_STATUS,&linked);
            if(!linked){printf("FAIL link %s\n",argv[i]);++bad;continue;}
            glUseProgram(program);glDrawArrays(GL_POINTS,0,1);glFinish();
            printf("%7.0f ms %s\n",std::chrono::duration<double,std::milli>(std::chrono::steady_clock::now()-begin).count(),argv[i]);
            glDeleteProgram(program);glDeleteShader(fs);}
        printf("compiled %d of %d\n",argc-1-bad,argc-1);return bad?1:0;
    }
    const int W=1024,H=1024,N=W*H;
    std::string vs="#version 320 es\nvoid main(){vec2 p=vec2(gl_VertexID==1?3.0:-1.0,gl_VertexID==2?3.0:-1.0);gl_Position=vec4(p,0,1);}\n";
    std::string fs=std::string("#version 320 es\nprecision highp float;\nprecision highp int;\n")+th175_exact::glsl()+
        "uniform highp usampler2D operands;layout(location=0) out highp uvec4 result;\n"
        "void main(){highp uvec4 t=texelFetch(operands,ivec2(gl_FragCoord.xy),0);\n"
        " highp float a=uintBitsToFloat(t.x),b=uintBitsToFloat(t.y),c=uintBitsToFloat(t.z);\n"
        " precise highp float hw=fma(a,b,c);\n"
        " highp float plain=a*b+c;\n"
        " result=uvec4(floatBitsToUint(hw),floatBitsToUint(th175_fma(a,b,c)),floatBitsToUint(plain),floatBitsToUint(th175_x(a*b)+c));}\n";
    GLuint program=glCreateProgram();glAttachShader(program,stage(GL_VERTEX_SHADER,vs));glAttachShader(program,stage(GL_FRAGMENT_SHADER,fs));glLinkProgram(program);
    GLint linked;glGetProgramiv(program,GL_LINK_STATUS,&linked);if(!linked){fprintf(stderr,"link failed\n");return 2;}
    GLuint input,output,fbo,vao;glGenTextures(1,&input);glGenTextures(1,&output);glGenFramebuffers(1,&fbo);glGenVertexArrays(1,&vao);
    glBindTexture(GL_TEXTURE_2D,output);glTexStorage2D(GL_TEXTURE_2D,1,GL_RGBA32UI,W,H);
    glBindFramebuffer(GL_FRAMEBUFFER,fbo);glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,output,0);
    if(glCheckFramebufferStatus(GL_FRAMEBUFFER)!=GL_FRAMEBUFFER_COMPLETE){fprintf(stderr,"framebuffer incomplete\n");return 2;}
    glBindTexture(GL_TEXTURE_2D,input);glTexStorage2D(GL_TEXTURE_2D,1,GL_RGBA32UI,W,H);
    glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_NEAREST);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_NEAREST);
    glUseProgram(program);glUniform1i(glGetUniformLocation(program,"operands"),0);glBindVertexArray(vao);glViewport(0,0,W,H);
    std::mt19937 rng(175);
    auto random_float=[&](int lo,int hi){uint32_t e=(uint32_t)std::uniform_int_distribution<int>(lo,hi)(rng);return (rng()&0x807fffffu)|(e<<23);};
    // Operand sets: any bits; exponents close together (alignment, carries); c near -a*b
    // (cancellation); results near the denormal and overflow limits.
    const char *names[]={"any bits","near exponents","cancellation","small results","large results","short significands"};
    bool failed=false;
    for(int set=0;set<6;++set){
        std::vector<uint32_t> in((size_t)N*4),out((size_t)N*4);
        for(int i=0;i<N;++i){
            uint32_t a,b,c;
            switch(set){
            case 0:a=rng();b=rng();c=rng();break;
            case 1:{int e=std::uniform_int_distribution<int>(60,190)(rng);a=random_float(e-8,e+8);b=random_float(127-8,127+8);c=random_float(e-30,e+30);break;}
            case 2:{a=random_float(100,150);b=random_float(100,150);float p=bits(a)*bits(b);int d=std::uniform_int_distribution<int>(-40,40)(rng);
                    c=ubits(-p);c=(uint32_t)((int64_t)c+d);if(rng()&1)c^=0x80000000u;break;}
            case 3:a=random_float(1,70);b=random_float(1,70);c=random_float(0,30);break;
            case 4:a=random_float(180,254);b=random_float(120,200);c=random_float(200,254);break;
            default:a=random_float(110,140)&0xffff0000u;b=random_float(110,140)&0xffff0000u;c=random_float(90,160)&0xffffff00u;break;
            }
            in[(size_t)i*4]=a;in[(size_t)i*4+1]=b;in[(size_t)i*4+2]=c;in[(size_t)i*4+3]=0;
        }
        glBindTexture(GL_TEXTURE_2D,input);glTexSubImage2D(GL_TEXTURE_2D,0,0,0,W,H,GL_RGBA_INTEGER,GL_UNSIGNED_INT,in.data());
        glDrawArrays(GL_TRIANGLES,0,3);
        glReadPixels(0,0,W,H,GL_RGBA_INTEGER,GL_UNSIGNED_INT,out.data());
        if(glGetError()!=GL_NO_ERROR){fprintf(stderr,"GL error\n");return 2;}
        long hw_soft=0,hw_cpu=0,soft_cpu=0,plain_fma=0,split_fma=0;int shown=0;
        for(int i=0;i<N;++i){
            uint32_t a=in[(size_t)i*4],b=in[(size_t)i*4+1],c=in[(size_t)i*4+2];
            uint32_t hw=out[(size_t)i*4],soft=out[(size_t)i*4+1],plain=out[(size_t)i*4+2],split=out[(size_t)i*4+3],cpu=expected(a,b,c);
            if(!same(hw,soft)){++hw_soft;if(shown++<5)printf("  %08x %08x %08x: hw %08x soft %08x cpu %08x\n",a,b,c,hw,soft,cpu);}
            hw_cpu+=!same(hw,cpu);soft_cpu+=!same(soft,cpu);plain_fma+=!same(plain,hw);split_fma+=!same(split,hw);
        }
        printf("%-18s %d triples: soft!=hw %ld, hw!=cpu %ld, soft!=cpu %ld; plain a*b+c!=fma %ld, product rounded first!=fma %ld\n",
            names[set],N,hw_soft,hw_cpu,soft_cpu,plain_fma,split_fma);
        failed|=hw_soft!=0;
    }
    printf(failed?"GL_EXACT FAIL\n":"GL_EXACT OK\n");
    return failed?1:0;
}
