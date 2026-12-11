#!/usr/bin/env python3
"""Check deferred Canvas bindings and explicit diagnostics at unsupported boundaries."""
import argparse
import os
from pathlib import Path
import subprocess
import struct
import tempfile


def main():
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('binary',type=Path);args=parser.parse_args();count=0
    env=os.environ.copy();env.update(SDL_VIDEO_DRIVER='dummy',SDL_AUDIO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
    with tempfile.TemporaryDirectory(prefix='th175-canvas-api-') as folder:
        root=Path(folder);script=root/'test.nut';mounts=root/'mount.tsv'
        def run(code,expected=0,message=None,flags=('--sdl',),gpu=False):
            nonlocal count
            script.write_text(code);value=0x811c9dc5
            for byte in b'test.nut':value=((value^byte)*0x1000193)&0xffffffff
            mounts.write_text(f'{value:08x}\t{script}\n')
            selected=env
            if gpu:
                selected=os.environ.copy();selected.pop('SDL_VIDEO_DRIVER',None);selected.update(SDL_RENDER_DRIVER='opengles2',SDL_AUDIO_DRIVER='dummy')
            result=subprocess.run([str(args.binary.resolve()),str(mounts),'test.nut',*flags],env=selected,capture_output=True,text=True,timeout=10)
            assert result.returncode==expected,(result.returncode,result.stdout,result.stderr)
            if message:assert message in result.stdout,(message,result.stdout,result.stderr)
            count+=1
        run('local c=_composition_create_canvas(8);c.clear();c.publish();c.clear();c.publish();c=null;collectgarbage();',message='CANVAS rendered submissions=2',flags=('--sdl','--canvas-flush'),gpu=True)
        run('local c=_composition_create_canvas(2);c.clear();c.clear();if(c.plot(_composition_create_dot())!=c)throw "chain";',message='CANVAS queue full capacity=2')
        for n in (0,1,1048577,2147483647):run(f'_composition_create_canvas({n});',1,'queue size must be between')
        run('_composition_create_canvas(4).clear(1);',1,'canvas.clear()')
        run('_composition_create_canvas(4).publish(1);',1,'canvas.publish()')
        run('_composition_create_canvas(4).publish();',message='CANVAS rendered submissions=1',flags=('--sdl','--canvas-flush'),gpu=True)
        run('_composition_create_canvas(4).clear();',1,"the index 'clear' does not exist",flags=('--metadata',))
        run('_composition_create_canvas(4).clear();',message='SUMMARY result=success')
        run('local c=_composition_create_canvas(4);for(local i=0;i<4096;i++)c.publish();',1,'composition publish queue is full')
        prefix='local c=_composition_create_canvas(8);local d=_composition_create_dot();'
        run(prefix+'if(d.width!=1 || d.height!=1 || d.tall!=0 || typeof d.width!="integer")throw "image dimensions"; if(c.plot(d)!=c || c.color(1,0,0)!=c || c.translate(2,3)!=c || c.scale(4,5)!=c || c.rotate(0)!=c || c.center(0,0)!=c || c.clipping(0,0,0,1,1,0)!=c || c.blend(0,1)!=c || c.pixelshader(null)!=c)throw "chain return";c.publish();d=null;c=null;collectgarbage();')
        run(prefix+'c.scale(1,1);c.rotate(0);c.color(1,0,0);c.pixelshader(null);c.clear();c.color(0,1,0);')
        run(prefix+'c.blit(1,2,3,4,d,0,0,0,1);c.publish();')
        run(prefix+'local s=_composition_create_sprite(d,0,0,-1,-1,0,0);c.blit(1,2,3,4,s,0,0,0,1);c.publish();s=null;d=null;collectgarbage();')
        run(prefix+'c.plot(d,d);c.plot(d,d,d,d);c.origin(2,-3);')
        run('local c=_composition_create_canvas(2);for(local i=0;i<10000;i++)c.origin(i,-i);c.publish();',flags=('--sdl','--canvas-flush'),message='CANVAS rendered submissions=1',gpu=True)
        run(prefix+'c.plot(d,d,d,d,d);',1,'one to four resources')
        run(prefix+'c.plot(null);',1,'requires an image/dot/RenderTarget')
        run(prefix+'c.plot(_composition_create_textbox());')
        run(prefix+'c.plot(_dynamictexture_create_ripple(256,256));',1,'ripple plot geometry is not implemented')
        run(prefix+'c.color(1,0);',1,'invalid canvas modifier argument count')
        run(prefix+'c.scale("bad",2);',1,'numeric parameter must be a number')
        # The original stores non-finite values as given (Marisa Normal translates by NaN).
        run(prefix+'c.plot(d).color(1e100,0,0).translate(0.0/0.0,0.0/0.0);')
        run(prefix+'c.blend("bad",1);',1,'mode must be an integer')
        run(prefix+'c.pixelshader(d);',1,'requires a pixelshader instance')
        run(prefix+'local x=d.unknown;',1,'unsupported image property')
        run(prefix+'c.plot(d).center(0,0,"ignored").scale(2,3,"ignored").translate(1,2,"ignored");')
        # Exercise the actual SQ -> native binding -> queue -> GL -> window path.
        screenshot=root/'chain.bmp'
        run('_system_set_clientrect(32,24);local a=_composition_create_canvas(16);local b=_composition_create_canvas(16);local d=_composition_create_dot();a.clear();a.plot(d).scale(5,4,"ignored");if(b.color(1,0,0)!=b)throw "wrong receiver";b.translate(2,3,"ignored").blend(0,1);a.publish();b.color(0,0,1);b.plot(d).scale(6,5).translate(20,9).color(0,1,0).blend(0,1);b.publish();d=null;a=null;b=null;collectgarbage();',flags=('--sdl','--resolution','32x24','--canvas-capture',str(screenshot)),gpu=True,message='CANVAS rendered submissions=2')
        data=screenshot.read_bytes();assert data[:2]==b'BM'
        offset=struct.unpack_from('<I',data,10)[0];width,height=struct.unpack_from('<ii',data,18);bits=struct.unpack_from('<H',data,28)[0]
        assert (width,abs(height))==(32,24) and bits in (24,32),(width,height,bits)
        stride=((width*bits+31)//32)*4
        for y in range(24):
            row=y if height<0 else height-1-y
            for x in range(32):
                b,g,r=data[offset+row*stride+x*(bits//8):offset+row*stride+x*(bits//8)+3]
                expected=(255,0,0) if 2<=x<7 and 3<=y<7 else (0,255,0) if 20<=x<26 and 9<=y<14 else (0,0,0)
                assert (r,g,b)==expected,(x,y,(r,g,b),expected)
        # Sprite binding, sentinel dimensions, queue ownership, and actual pixels. A
        # Sprite's first draw has no area (prepare 0f380df0 draws the previous
        # prepare's geometry, zero after the constructor), so it is plotted twice; a
        # frame renders only the last publish, so both plots share one.
        sprite_capture=root/'sprite.bmp'
        run('_system_set_clientrect(32,24);local c=_composition_create_canvas(8);local d=_composition_create_dot();local s=_composition_create_sprite(d,0,0,-1,-1,0,0);if(s.width!=1 || s.height!=1)throw "sprite dimensions";c.clear();for(local i=0;i<2;i++)c.plot(s).scale(5,4).translate(2,3).color(1,0,0).blend(0,1);c.publish();s=null;d=null;c=null;collectgarbage();',flags=('--sdl','--resolution','32x24','--canvas-capture',str(sprite_capture)),gpu=True,message='CANVAS rendered submissions=1')
        data=sprite_capture.read_bytes();offset=struct.unpack_from('<I',data,10)[0];width,height=struct.unpack_from('<ii',data,18);bits=struct.unpack_from('<H',data,28)[0];stride=((width*bits+31)//32)*4
        assert (width,abs(height))==(32,24) and bits in (24,32)
        for y in range(24):
            row=y if height<0 else height-1-y
            for x in range(32):
                b,g,r=data[offset+row*stride+x*(bits//8):offset+row*stride+x*(bits//8)+3]
                expected=(255,0,0) if 2<=x<7 and 3<=y<7 else (0,0,0)
                assert (r,g,b)==expected,(x,y,(r,g,b),expected)
    print(f'{count} canvas API checks passed')


if __name__=='__main__':main()
