#!/usr/bin/env python3
"""Behavioral checks for real font loading, textbox textures and canvas targets."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile


def fnv(name):
    value=0x811c9dc5
    for byte in name.encode():value=((value^byte)*0x1000193)&0xffffffff
    return f'{value:08x}'


def main():
    project=Path(__file__).resolve().parent.parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('binary',type=Path)
    parser.add_argument('--extract',type=Path,default=project/'work/extract')
    args=parser.parse_args();count=0
    manifest=json.loads((args.extract/'manifest.json').read_text())
    fonts={v['name']:(args.extract/v['package']/v['file']).resolve() for v in manifest['effective'].values() if v.get('name','').startswith('data/font/')}
    assert len(fonts)==9
    env=os.environ.copy();env.update(SDL_VIDEO_DRIVER='dummy',SDL_AUDIO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
    prefix='local t=_composition_create_textbox(); t.fontface="test"; '
    with tempfile.TemporaryDirectory(prefix='th175-text-api-') as directory:
        root=Path(directory);script=root/'test.nut';mounts=root/'mount.tsv';resource=root/'rt.def';resource.write_text('RenderTarget\nwidth=64\nheight=32\n')
        def run(source,expected=0,message=None,default=True,extra=None):
            nonlocal count
            script.write_text(source)
            rows={fnv('test.nut'):script,fnv('data/test.def'):resource}
            if default:rows.update({fnv(k):v for k,v in fonts.items()})
            if extra:rows.update(extra)
            mounts.write_text(''.join(f'{k}\t{v}\n' for k,v in rows.items()))
            result=subprocess.run([str(args.binary.resolve()),str(mounts),'test.nut','--sdl'],env=env,capture_output=True,text=True,timeout=10)
            assert result.returncode==expected,(result.returncode,result.stdout,result.stderr)
            if message:assert message in result.stdout,(message,result.stdout,result.stderr)
            count+=1;return result.stdout
        log=run(prefix+'if(t.fontsize!=16 || t.font_weight!=400 || t.codepage!=65001 || t.width!=-1 || t.height!=-1) throw "defaults"; t.settext(""); if(t.width!=-1) throw "empty initial width";',default=False)
        assert 'texture=0x0' in log
        source=''
        for i,path in enumerate(fonts):source+=f'if(_composition_addfont({json.dumps(path)},"test{i}")!=-2147467259) throw "font return code";'
        source+='local t=_composition_create_textbox();for(local i=0;i<9;i++){t.font_face="test"+i;t.font_size=24;t.set_text("東方剛欲異聞");if(t.width<=0 || t.height<24) throw "font metrics";}t=null;collectgarbage();'
        log=run(source);assert len(re.findall(r'covered_pixels=[1-9][0-9]*',log))==9
        run(prefix+'t.font_size=12.9;t.fontweight=900;t.char_spacing=-1;t.line_spacing=3;t.width=300;t.h_align=1;t.codepage=65001;if(t.fontsize!=12 || t.font_weight!=900 || t.wordwrap_width!=300) throw "property aliases";t.settext("ＡＢ\\n日本語");if(t.width<=0) throw "unicode layout";t.set_text("");if(t.width!=0 || t.height!=0) throw "clear";')
        run(prefix+'t.settext("A"); local old=t.width; t.fontsize=32; if(t.width!=old) throw "setter rebuilt glyph run";t.settext("A");if(t.width<=old) throw "new size ignored";')
        run(prefix+'t.settext("A"); local old=t.width;try{t.settext(format("%c%c",192,128));}catch(e){}if(t.width!=old)throw "failed settext changed old run";')
        run(prefix+'if(t.set_characteroffset("噴興",1,2.5)!=null)throw "offset return";t.settext("噴A");local old=t.width;t.set_characteroffset("噴",-1.25,-2.75);if(t.width!=old)throw "offset rebuild";t.settext("噴A");if(t.width!=old)throw "offset changes width";')
        run(prefix+'t.set_characteroffset("",0,0);t.set_characteroffset(12,"x",null);t.settext("A");')
        run(prefix+'t.set_characteroffset("A",1);',1,'set_characteroffset(character, x, y)')
        run(prefix+'t.set_characteroffset("A",32769,0);',1,'offset outside prototype range')
        run(prefix+'t.set_characteroffset(format("%c%c",192,128),0,0);',1,'invalid UTF-8')
        run(prefix+'t.codepage=932;t.set_characteroffset("A",0,0);',1,'offsets only support UTF-8')
        run(prefix+'t.settext("A");',1,'font alias not registered',default=False)
        run('_composition_create_textbox(1);',1,'create_textbox()')
        run(prefix+'t.fontsize=0;',1,'outside prototype range')
        run(prefix+'t.fontface=12;',1,'expects a string')
        run(prefix+'t.texture_margin=5;',1,'unsupported textbox property')
        run(prefix+'t.settext(1);',1,'expects a string')
        run(prefix+'t.codepage=932;t.settext("A");',1,'only supports UTF-8')
        run(prefix+'t.settext("A");local w=t.width;t.settext("AA\\nAA");local h=t.height,w2=t.width;t.wordwrap=2;t.width=w*2;t.settext("AAAA");if(t.height!=h || t.width!=w2) throw "wordwrap break";')
        run(prefix+'t.wordwrap=2;t.width=1;t.settext("A");',1,'wider than its wrap width')
        run(prefix+'t.quality=1;t.settext("A");',1,'quality is not implemented')
        # Run builder 0f375460: unknown \\X[..] commands are consumed; \\S/\\W restyle the glyphs after them.
        run(prefix+'t.settext("A");local w=t.width;t.settext("\\\\c[255,0,0]A");if(t.width!=w)throw "ignored command changed layout";')
        run(prefix+'t.fontsize=24;t.settext("\\\\S[12]A");local w=t.width;if(t.height!=24)throw "line keeps textbox size";t.fontsize=12;t.settext("A");if(t.width!=w)throw "\\\\S glyph width";')
        run(prefix+'t.settext("\\\\S[0]A");',1,'outside implemented range')
        run(prefix+'t.settext("\\\\C[255,0,0]A\\\\C[255,0,0]B");')
        run(prefix+'t.settext("\\\\C[256,0,0]A");',1,'outside RGB byte range')
        run(prefix+'t.settext("\\\\C[1,2]A");',1,'invalid textbox color command')
        # Mixed colours render as per-colour layers (story stage list: red line, then white lines).
        run(prefix+'t.settext("A\\\\C[255,0,0]B");')
        run(prefix+'t.settext("\\\\C[220,0,0]A\\n\\\\C[255,255,255]B\\n");')
        run(prefix+'t.settext(format("%c%c%c",237,160,128));',1,'invalid UTF-8 codepoint')
        run('_composition_addfont("missing","test");',1,'font resource not mounted')
        bad=root/'bad.font';bad.write_bytes(b'NOT A FONT')
        run('_composition_addfont("bad","test");',1,'FT_New_Memory_Face',extra={fnv('bad'):bad})
        run('local c=_composition_create_canvas(16);local r=_composition_create_resource("data/test.def");c.setrendertarget(r);c.rendertarget(0,r);r=null;collectgarbage();',message='CANVAS target assigned slot=0 size=64x32')
        run('local c=_composition_create_canvas();c.setrendertarget(_composition_create_dot());',1,'must be a RenderTarget resource')
        run('local c=_composition_create_canvas();c.setrendertarget(1,_composition_create_resource("data/test.def"));',1,'only canvas target slot 0')
    print(f'{count} textbox/font/canvas API checks passed')


if __name__=='__main__':main()
