#!/usr/bin/env python3
"""Cross-reference bytecode member reads with evidenced native registrations.

GETK/PREPCALLK are static key reads/calls, not proof of root/global scope.
Dynamic property names and keys computed at runtime are not enumerated here.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import sys

sys.path.insert(0,str(Path(__file__).resolve().parent))
from sqbc import Closure


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('extract',type=Path)
    parser.add_argument('--native',type=Path,required=True)
    parser.add_argument('--out',type=Path,required=True)
    args=parser.parse_args()
    root=args.extract.resolve();manifest=json.loads((root/'manifest.json').read_text())
    native=json.loads(args.native.read_text())
    registrations=defaultdict(list)
    for r in native['registrations']:registrations[r['name']].append(r)
    references=defaultdict(list);loaded=0;functions=0;instructions=0
    for h,row in sorted(manifest['effective'].items()):
        if row['type']!='nut':continue
        closure=Closure((root/row['package']/row['file']).read_bytes(),capture=True)
        loaded+=1;functions+=closure.functions;instructions+=closure.instructions
        for prototype in closure.prototypes:
            for i,(a1,op,a0,a2,a3) in enumerate(prototype['instructions']):
                if op not in (8,9) or not 0<=a1<len(prototype['literals']):continue
                key=prototype['literals'][a1]
                if not isinstance(key,str):continue
                if key not in registrations and not key.startswith('_'):continue
                line=None
                for n,offset in prototype['lines']:
                    if offset<=i:line=n
                references[key].append({'hash':h,'source':prototype['source'],
                    'function':prototype['name'],'depth':prototype['depth'],
                    'instruction':i,'line':line,'operation':'PREPCALLK' if op==8 else 'GETK'})
    matched={key:{'registrations':registrations[key],'references':rows} for key,rows in sorted(references.items()) if key in registrations}
    unresolved={key:rows for key,rows in sorted(references.items()) if key not in registrations}
    summary={'scripts':loaded,'functions':functions,'instructions':instructions,
             'matched_native_names':len(matched),'unmatched_underscore_keys':len(unresolved)}
    args.out.write_text(json.dumps({'summary':summary,'matched':matched,
                                  'unmatched_underscore_keys':unresolved},ensure_ascii=True,indent=2)+'\n')
    print(json.dumps(summary,indent=2))
    print('Unmatched keys:',', '.join(unresolved))


if __name__=='__main__':main()
