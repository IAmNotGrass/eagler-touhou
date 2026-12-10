#!/usr/bin/env python3
"""Check real map recovery plus synthetic corrupt-input and Canvas binding cases."""
import argparse,json,os,struct,subprocess,tempfile,zlib
from pathlib import Path

def fnv(s):
 h=0x811c9dc5
 for b in s.encode():h=((h^b)*0x1000193)&0xffffffff
 return h

def png():
 def chunk(k,b):return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b)&0xffffffff)
 return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',8,4,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+b'\xff\0\0\xff'*4+b'\0\xff\0\xff'*4 for y in range(4))))+chunk(b'IEND',b'')

def fixtures():
 path=b'data/atlas.png\0';image=struct.pack('<I',32+len(path))+bytes.fromhex('240690ef7588264b8e36857ae859c613')+struct.pack('<3I',12,1,len(path))+path
 records=[]
 for i in range(2):
  blob=struct.pack('<I',52+len(image))+bytes.fromhex('c124077bf6d3694fa27ab77db07dd708')+image+struct.pack('<2I6f',0,1,i*4,0,4,4,0,0)
  fields=[0,i*4,0,4,4,0,15]+[0]*20
  records.append(struct.pack('<H27i',i,*fields)+blob)
 definition=b'ATD1'+struct.pack('<4I',20,2,108,20)+b''.join(records)
 map=b'ATM1'+struct.pack('<7I',32,2,3,4,1,12,32)+struct.pack('<6H',0,1,65535,1,0,1)
 return definition,map

def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('binary',type=Path);p.add_argument('--extract',type=Path,default=Path('work/extract'));p.add_argument('--work',type=Path,default=Path('work/tilemap-tests'));a=p.parse_args();a.work.mkdir(parents=True,exist_ok=True)
 definition,map=fixtures();cases=[]
 def case(n,s,error='',d=definition,m=map,gpu=False):cases.append((n,s,error,d,m,gpu))
 prefix='local m=_tilemap_restorefile("data/test.tiledef","data/test.tilemap");'
 case('missing_definition','if(_tilemap_restorefile("absent.tiledef","data/test.tilemap")!=null)throw "missing definition";')
 case('missing_map','if(_tilemap_restorefile("data/test.tiledef","absent.tilemap")!=null)throw "missing map";')
 case('properties',prefix+'if(m.rows!=2||m.cols!=3||m.gridsize!=4||m.numlayer!=1||m.layer.len()!=1)throw "dimensions";local c=m.chip[1];if(c.left!=4||c.width!=4||c.height!=4||c.barrier!=15||c.source_file!="data/atlas.png"||m.chip[65535]!=null)throw "chip";')
 # The map itself is a table (native: shared delegate + layer/chip newslots).
 case('default_delegates',prefix+'if(typeof m!="table"||typeof m.weakref()!="weakref"||m.weakref().ref()!=m||typeof m.tostring()!="string")throw "map delegate";foreach(o in [m.layer,m.chip,m.layer[0],m.chip[0]]){local w=o.weakref();if(typeof w!="weakref"||w.ref()!=o||typeof o.tostring()!="string"||typeof o.getclass()!="class")throw "delegate";}')
 case('weakref_release',prefix+'local w=m.weakref();m=null;collectgarbage();if(w.ref()!=null)throw "weakref retained map";')
 case('grid',prefix+'local l=m.layer[0];if(l.get(0,0)!=0||l.get(1,0)!=1||l.get(2,0)!=65535||l.get(-1,0)!=65535||l.get(3,0)!=65535)throw "get";l.put(0,0,-1);if(l.get(0,0)!=65535)throw "empty";l.clear();if(l.get(1,1)!=65535)throw "clear";')
 case('chip_set',prefix+'local c=m.chip[0];c.width=3;c.flag9=-7;c.value9=123;if(c.width!=3||c.flag9!=-7||c.value9!=123)throw "set";')
 case('bad_layer',prefix+'local l=m.layer[1];','layer not found')
 case('bad_index',prefix+'local c=m.chip["bad"];',"the index 'bad' does not exist")
 case('bad_property',prefix+'local x=m.absent;','index not found')
 case('readonly_map',prefix+'m.cols=7;',"can't set value")
 case('released',prefix+'_tilemap_destroy(m);local x=m.cols;','released tilemap')
 case('layer_lease',prefix+'local l=m.layer[0];m=null;collectgarbage();if(l.get(0,0)!=0)throw "lost map";')
 case('bad_ATM_magic','_tilemap_restorefile("data/test.tiledef","data/test.tilemap");','ATM1 header',m=b'BAD!'+map[4:])
 case('bad_ATM_stride','_tilemap_restorefile("data/test.tiledef","data/test.tilemap");','ATM1 layer size',m=map[:24]+struct.pack('<I',2)+map[28:])
 case('truncated_map','_tilemap_restorefile("data/test.tiledef","data/test.tilemap");','ATM1 layer size',m=map[:-1])
 case('bad_ATD_magic',prefix,'ATD1 header',d=b'BAD!'+definition[4:])
 case('truncated_def',prefix,'resource length',d=definition[:-1])
 case('trailing_def',prefix,'trailing ATD1',d=definition+b'x')
 case('undefined_chip',prefix,'undefined chip',m=map[:-2]+struct.pack('<H',5))
 bad=bytearray(definition);struct.pack_into('<I',bad,20+110,0xffffffff);case('bad_blob_size',prefix,'resource length',d=bytes(bad))
 bad=bytearray(definition);bad[20+110+24]=0;case('unknown_child_type',prefix,'unknown tile resource type',d=bytes(bad))
 # Each chip is a composition Sprite whose first draw has no area (notes/28 round 20), so every case draws the layer twice.
 for name,suffix in [('active_area','local c=_composition_create_canvas(16);c.clear();_tilemap_set_activearea(m,4,0,0,0);m.layer[0].plot(c);m.layer[0].plot(c);c.publish();'),('canvas_tiles','local c=_composition_create_canvas(16);c.clear();c.plot(m.layer[0]).clipping(2,1,0,9,7,0);c.plot(m.layer[0]).clipping(2,1,0,9,7,0);c.publish();m=null;collectgarbage();'),('immediate_layer','local c=_composition_create_canvas(16);c.clear();m.layer[0].plot(c);m.layer[0].plot(c);c.publish();m=null;collectgarbage();')]:case(name,'_system_set_clientrect(32,24);'+prefix+suffix,gpu=True)
 results=[]
 with tempfile.TemporaryDirectory(prefix='th175-tile-') as directory:
  root=Path(directory);(root/'atlas.png').write_bytes(png())
  for name,script,error,d,m,gpu in cases:
   (root/'test.nut').write_text(script);(root/'def').write_bytes(d);(root/'map').write_bytes(m)
   mount=root/'mount.tsv';mount.write_text(''.join(f'{fnv(n):08x}\t{root/f}\n' for n,f in [('test.nut','test.nut'),('data/test.tiledef','def'),('data/test.tilemap','map'),('data/atlas.png','atlas.png')]))
   env=os.environ.copy();env.update(SDL_AUDIO_DRIVER='dummy');flags=['--sdl']
   # The client rectangle only sizes the window; the 32x24 screen is the resolution (composition 0f372500).
   if gpu:env.update(SDL_RENDER_DRIVER='opengles2');env.pop('SDL_VIDEO_DRIVER',None);flags+=['--resolution','32x24','--canvas-capture',str(a.work/(name+'.bmp'))]
   else:env.update(SDL_VIDEO_DRIVER='dummy',SDL_RENDER_DRIVER='software')
   r=subprocess.run([str(a.binary.resolve()),str(mount),'test.nut',*flags],capture_output=True,text=True,env=env,timeout=30);(a.work/(name+'.log')).write_text(r.stdout+r.stderr)
   assert r.returncode==(1 if error else 0) and (not error or error in r.stdout+r.stderr),(name,r.returncode,r.stdout,r.stderr)
   if name in ('canvas_tiles','immediate_layer','active_area'):
    b=(a.work/(name+'.bmp')).read_bytes();offset=struct.unpack_from('<I',b,10)[0];w,h=struct.unpack_from('<2i',b,18);bits=struct.unpack_from('<H',b,28)[0];stride=((w*bits+31)//32)*4;assert (w,abs(h))==(32,24)
    for y in range(24):
     for x in range(32):
      actual=tuple(reversed(b[offset+(y if h<0 else h-1-y)*stride+x*(bits//8):][:3]));xx=x+(2 if name=='canvas_tiles' else 0);yy=y+(1 if name=='canvas_tiles' else 0);ids=[[0,1,65535],[1,0,1]];ident=ids[yy//4][xx//4] if yy<8 and xx<12 else 65535;ident=ident if name!='active_area' or (xx//4==1 and yy//4==0) else 65535;expected=(255,0,0) if ident==0 else (0,255,0) if ident==1 else (0,0,0);assert actual==expected,(x,y,actual,expected)
   results.append({'name':name,'exit':r.returncode,'expectedFailure':bool(error)})
  manifest=json.loads((a.extract/'manifest.json').read_text());rows=[]
  for key,row in manifest['effective'].items():rows.append(f'{key}\t{(a.extract/row["package"]/row["file"]).resolve()}\n')
  script=root/'actual.nut';script.write_text('local m=_tilemap_restorefile("data/map/stage.tiledef","data/map/tutorial_reimu.tilemap");if(m.cols!=200||m.rows!=12||m.gridsize!=32||m.layer.len()!=5)throw "real dimensions";local filled=0;for(local z=0;z<5;z++)for(local y=0;y<12;y++)for(local x=0;x<200;x++)if(m.layer[z].get(x,y)!=65535)filled++;if(filled!=732)throw "real grid";if(m.chip[0]!=null||m.chip[4]==null||m.chip[4].barrier!=15)throw "used-only";print("REAL_TILEMAP_OK");')
  rows.append(f'{fnv("test.nut"):08x}\t{script}\n');(root/'mount.tsv').write_text(''.join(rows));env=os.environ.copy();env.update(SDL_AUDIO_DRIVER='dummy',SDL_VIDEO_DRIVER='dummy',SDL_RENDER_DRIVER='software');r=subprocess.run([str(a.binary.resolve()),str(root/'mount.tsv'),'test.nut','--sdl'],capture_output=True,text=True,env=env,timeout=30);(a.work/'actual-map.log').write_text(r.stdout+r.stderr);assert r.returncode==0,(r.returncode,r.stdout,r.stderr);results.append({'name':'actual_map','exit':r.returncode})
 (a.work/'api-result.json').write_text(json.dumps({'success':True,'checks':results},indent=2)+'\n');print(f'{len(results)} tilemap API checks passed')
if __name__=='__main__':main()
