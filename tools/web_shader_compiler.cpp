// Runtime conversion of player-supplied HLSL. No game shader is embedded here.
#include <glslang/Public/ShaderLang.h>
#include <glslang/Public/ResourceLimits.h>
#include <SPIRV/GlslangToSpv.h>
#include <spirv_glsl.hpp>
#include <spirv-tools/libspirv.hpp>
#include <emscripten/bind.h>
#include <algorithm>
#include <cctype>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

static std::vector<unsigned> compile_spirv(const std::string &source,bool hlsl) {
    static bool initialized=glslang::InitializeProcess();
    if(!initialized)throw std::runtime_error("glslang initialization failed");
    glslang::TShader shader(EShLangFragment);const char *text=source.c_str();shader.setStrings(&text,1);
    shader.setEntryPoint("main");shader.setAutoMapLocations(true);shader.setAutoMapBindings(true);
    shader.setEnvInput(hlsl?glslang::EShSourceHlsl:glslang::EShSourceGlsl,EShLangFragment,hlsl?glslang::EShClientVulkan:glslang::EShClientOpenGL,hlsl?100:330);
    shader.setEnvClient(hlsl?glslang::EShClientVulkan:glslang::EShClientOpenGL,hlsl?glslang::EShTargetVulkan_1_0:glslang::EShTargetOpenGL_450);
    shader.setEnvTarget(glslang::EShTargetSpv,glslang::EShTargetSpv_1_0);
    auto messages=EShMsgSpvRules;
    if(hlsl){
        shader.setHlslIoMapping(true);shader.setEnvTargetHlslFunctionality1();
        shader.setShiftBinding(glslang::EResTexture,0);shader.setShiftBinding(glslang::EResSampler,16);shader.setShiftBinding(glslang::EResUbo,32);
        messages=static_cast<EShMessages>(messages|EShMsgVulkanRules|EShMsgReadHlsl|EShMsgHlslOffsets);
    }
    if(!shader.parse(GetDefaultResources(),hlsl?100:330,false,messages))throw std::runtime_error(shader.getInfoLog());
    glslang::TProgram program;program.addShader(&shader);
    if(!program.link(messages)||!program.mapIO())throw std::runtime_error(program.getInfoLog());
    std::vector<unsigned> words;glslang::SpvOptions options;options.disableOptimizer=false;
    glslang::GlslangToSpv(*program.getIntermediate(EShLangFragment),words,&options);
    spvtools::SpirvTools validator(hlsl?SPV_ENV_VULKAN_1_0:SPV_ENV_OPENGL_4_5);std::string diagnostics;
    validator.SetMessageConsumer([&](spv_message_level_t,const char*,const spv_position_t&,const char *message){diagnostics+=message;diagnostics+='\n';});
    if(!validator.Validate(words))throw std::runtime_error("SPIR-V validation failed: "+diagnostics);
    return words;
}
static void type_layout(spirv_cross::Compiler &compiler,const spirv_cross::SPIRType &type,std::ostream &out){
    out<<int(type.basetype)<<':'<<type.width<<':'<<type.vecsize<<':'<<type.columns<<'[';
    for(size_t i=0;i<type.array.size();++i)out<<type.array[i]<<':'<<type.array_size_literal[i]<<',';
    out<<']';
    for(unsigned i=0;i<type.member_types.size();++i){
        const auto &member=compiler.get_type(type.member_types[i]);out<<'{';
        // Member spelling and compiler-specific type IDs do not affect bytes.
        out<<compiler.type_struct_member_offset(type,i)<<',';
        if(!member.array.empty())out<<compiler.type_struct_member_array_stride(type,i);
        out<<',';if(member.columns>1)out<<compiler.type_struct_member_matrix_stride(type,i);
        out<<','<<compiler.has_member_decoration(type.self,i,spv::DecorationRowMajor)<<':';
        type_layout(compiler,member,out);out<<'}';
    }
}
static std::string layout(spirv_cross::Compiler &compiler){
    auto buffers=compiler.get_shader_resources(compiler.get_active_interface_variables()).uniform_buffers;
    if(buffers.size()>1)throw std::runtime_error("multiple constant blocks are unsupported");
    std::ostringstream out;
    for(const auto &buffer:buffers){const auto &type=compiler.get_type(buffer.base_type_id);out<<compiler.get_declared_struct_size(type)<<':';type_layout(compiler,type,out);}
    return out.str();
}
static emscripten::val convert(const std::string &source){
    auto result=emscripten::val::object();
    try{
        if(source.size()>262144)throw std::runtime_error("shader source exceeds 256 KiB");
        const auto words=compile_spirv(source,true);
        auto configure=[](spirv_cross::CompilerGLSL &compiler){
        const auto active=compiler.get_active_interface_variables();compiler.set_enabled_interface_variables(active);
        const auto resources=compiler.get_shader_resources(active);
        bool color=false,uv=false;
        for(const auto &input:resources.stage_inputs){
            auto semantic=compiler.get_decoration_string(input.id,spv::DecorationHlslSemanticGOOGLE);
            std::transform(semantic.begin(),semantic.end(),semantic.begin(),[](unsigned char ch){return std::toupper(ch);});
            const auto &type=compiler.get_type(input.type_id);
            if(type.basetype!=spirv_cross::SPIRType::Float||type.width!=32||type.columns!=1||!type.array.empty())throw std::runtime_error("unsupported shader input type");
            if((semantic=="COLOR"||semantic=="COLOR0")&&type.vecsize==4&&!color){compiler.set_name(input.id,"input_color");color=true;}
            else if((semantic=="TEXCOORD"||semantic=="TEXCOORD0")&&type.vecsize==2&&!uv){compiler.set_name(input.id,"input_texcord");uv=true;}
            else throw std::runtime_error("unsupported shader input semantic: "+semantic);
        }
        compiler.build_combined_image_samplers();
        for(const auto &sampler:compiler.get_combined_image_samplers()){
            unsigned unit=compiler.get_decoration(sampler.image_id,spv::DecorationBinding);
            if(unit>3)throw std::runtime_error("shader texture unit exceeds four inputs");
            compiler.set_name(sampler.combined_id,"SPIRV_Cross_Combinedtex"+std::to_string(unit)+"_sampler");
        }
        };
        // Compilation mutates SPIRV-Cross IR (including loop initializers).
        // Use a fresh IR for each target language, as the reference CLI does.
        spirv_cross::CompilerGLSL compiler(words);configure(compiler);
        const auto original_layout=layout(compiler);
        // Locals read before they are written start at zero, as in the original's shaders
        // (ending_pic.fx accumulates into an uninitialised `ave`; notes/28 round 8).
        auto options=compiler.get_common_options();options.version=330;options.es=false;options.enable_420pack_extension=false;options.force_zero_initialized_variables=true;compiler.set_common_options(options);
        const auto desktop=compiler.compile();
        spirv_cross::Compiler roundtrip(compile_spirv(desktop,false));
        if(original_layout!=layout(roundtrip))throw std::runtime_error("HLSL/GLSL constant byte layout mismatch");
        spirv_cross::CompilerGLSL essl(words);configure(essl);
        options.version=300;options.es=true;essl.set_common_options(options);
        const auto output=essl.compile();
        glslang::TShader check(EShLangFragment);const char *text=output.c_str();check.setStrings(&text,1);
        if(!check.parse(GetDefaultResources(),300,false,EShMsgDefault))throw std::runtime_error(check.getInfoLog());
        result.set("ok",true);result.set("glsl",output);result.set("layout",original_layout);result.set("layoutVerified",true);result.set("syntaxVerified",true);
    }catch(const std::exception &error){result.set("ok",false);result.set("error",std::string(error.what()));}
    return result;
}
EMSCRIPTEN_BINDINGS(th175_shader_compiler){emscripten::function("convert",&convert);}
