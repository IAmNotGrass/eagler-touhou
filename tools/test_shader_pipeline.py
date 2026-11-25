#!/usr/bin/env python3
"""Synthetic shader cache, invalidation and supported-interface checks."""
import argparse
import importlib.util
import json
from pathlib import Path
import tempfile

spec=importlib.util.spec_from_file_location('pipeline',Path(__file__).with_name('probe_shaders.py'))
pipeline=importlib.util.module_from_spec(spec);spec.loader.exec_module(pipeline)


def main():
    project=Path(__file__).resolve().parent.parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cross',type=Path,default=project/'work/vendor/spirv-cross/usr/bin/spirv-cross')
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='th175-shader-pipeline-') as directory:
        root=Path(directory);extracted=root/'extract';source=extracted/'package/shader.fx';source.parent.mkdir(parents=True)
        name='data/test.frag.fx';key=pipeline.fnv(name)
        (extracted/'manifest.json').write_text(json.dumps({'effective':{key:{'package':'package','file':'shader.fx'}}}))
        source.write_text('float4 main() : SV_Target { return float4(0.25,0.5,0.75,1.0); }')
        cache,reports=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert reports[0]['success']
        assert 'test.frag.gl330.frag' in cache.read_text()
        stamp=root/'out/data/test.frag.pipeline.json';before=stamp.stat().st_mtime_ns
        assert '#version 300 es' in (root/'out/data/test.frag.es300.frag').read_text()
        _,repeat=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert repeat==reports and stamp.stat().st_mtime_ns==before
        source.write_text('broken HLSL')
        _,failed=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert not failed[0]['success'] and cache.read_text()=='' and failed[0]['fingerprint']!=reports[0]['fingerprint']
        source.write_text('float4 main(float2 other:TEXCOORD7) : SV_Target { return float4(other,0.0,1.0); }')
        _,unsupported=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert not unsupported[0]['success'] and 'interface_error' in unsupported[0] and cache.read_text()==''
        # Member names and input declaration order do not define semantics.
        source.write_text('float4 main(float2 arbitraryUV:TEXCOORD0,float4 arbitraryColor:COLOR0) : SV_Target { return arbitraryColor*float4(arbitraryUV,0,1); }')
        _,semantic=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert semantic[0]['success']
        fragment=(root/'out/data/test.frag.gl330.frag').read_text()
        assert 'in vec2 input_texcord;' in fragment and 'in vec4 input_color;' in fragment
        source.write_text('struct I{float4 color:COLOR;float2 texcord:TEXCOORD7;};float4 main(I input):SV_Target{return input.color*float4(input.texcord,0,1);}')
        _,wrong_semantic=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert not wrong_semantic[0]['success'] and 'TEXCOORD7' in wrong_semantic[0]['interface_error']
        source.write_text('cbuffer C{int i;uint u;bool b;float f;float2 v;float2 pad;float a[2];row_major float4x4 m;};float4 main():SV_Target{return float4(i+u+b+f+v.x+pad.y,a[1],m[2][1],1);}')
        _,mixed=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert mixed[0]['success'],mixed
        reflection=json.loads((root/'out/data/test.frag.reflection.json').read_text())
        assert pipeline.block_layout(reflection)==pipeline.block_layout(json.loads((root/'out/data/test.frag.layout.json').read_text()))
        members=reflection['types'][reflection['ubos'][0]['type']]['members']
        assert [m['offset'] for m in members]==[0,4,8,12,16,24,32,64]
        assert members[-2]['array_stride']==16 and members[-1]['matrix_stride']==16
        source.write_text('cbuffer A{float a;};cbuffer B{float b;};float4 main():SV_Target{return a+b;}')
        _,multiple=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert not multiple[0]['success'] and 'multiple constant blocks' in multiple[0]['interface_error']
        source.write_text('cbuffer A{float a;float3 b;};float4 main():SV_Target{return float4(b,a);}')
        _,packed=pipeline.prepare(extracted,root/'out',args.cross,[name])
        assert not packed[0]['success'] and cache.read_text()=='' # HLSL offset 4 cannot be represented by std140 vec3.
    print('8 shader pipeline checks passed: cache/invalidation, semantics, mixed layout/strides, unsupported inputs/blocks/packing')


if __name__=='__main__':main()
