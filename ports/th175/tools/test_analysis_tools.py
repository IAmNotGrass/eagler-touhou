#!/usr/bin/env python3
"""Synthetic PE fixtures for relocation/header and registration extraction."""
from pathlib import Path
import struct
import sys
import tempfile
import unittest

sys.path.insert(0,str(Path(__file__).resolve().parent))
import modules
from native_inventory import scan


def fixture():
    data=bytearray(0x4000);data[:2]=b'MZ';struct.pack_into('<I',data,0x3c,0x80)
    pe=0x80;data[pe:pe+4]=b'PE\0\0'
    struct.pack_into('<H',data,pe+4,0x14c);struct.pack_into('<H',data,pe+6,2);struct.pack_into('<H',data,pe+20,0xe0)
    optional=pe+24;struct.pack_into('<H',data,optional,0x10b)
    struct.pack_into('<II',data,optional+56,0x4000,0x400);struct.pack_into('<I',data,optional+16,0x1000);struct.pack_into('<I',data,optional+28,0x10000000)
    for i,(rva,flags) in enumerate([(0x1000,0x60000020),(0x2000,0x40000040)]):
        p=optional+0xe0+40*i;struct.pack_into('<IIII',data,p+8,0x1000,rva,0x1000,0x400+0x1000*i)
        struct.pack_into('<I',data,p+36,flags)
    return data


class AnalysisTests(unittest.TestCase):
    def test_relocation_header_without_relocating_pointers_twice(self):
        data=fixture();struct.pack_into('<I',data,0x1010,0x01002000)
        modules.parse(data,0x01000000)
        self.assertEqual(struct.unpack_from('<I',data,0x80+24+28)[0],0x01000000)
        self.assertEqual(struct.unpack_from('<I',data,0x1010)[0],0x01002000)
        self.assertEqual(struct.unpack_from('<I',data,0x80+24+0xe0+20)[0],0x1000)

    def test_image_inside_merged_region(self):
        data=bytes(0x3000)+fixture()+bytes(0x2000)
        self.assertEqual(list(modules.image_headers(data,0x0139d000)),[(0x013a0000,0x4000)])
        with tempfile.TemporaryDirectory() as root:
            path=Path(root)/'region.bin';path.write_bytes(data)
            rows=[(0x0139d000,0x013a6000,path,'')]
            image=modules.read_image(rows,0x013a0000,0x4000)
            self.assertEqual(image,fixture())
            modules.parse(image,0x013a0000)
            self.assertEqual(struct.unpack_from('<I',image,0x80+24+28)[0],0x013a0000)

    def test_header_candidate_validation(self):
        self.assertEqual(list(modules.image_headers(bytes(0x80)+fixture(),0x1000000)),[])
        for field,value in [(0x80+24+56,0xffffffff),(0x80+24+56,0),(0x80+24+60,0x80)]:
            data=fixture();struct.pack_into('<I',data,field,value)
            self.assertEqual(list(modules.image_headers(data,0x1000000)),[])
        self.assertEqual(list(modules.image_headers(fixture()[:0x100],0x1000000)),[])

    def test_registration_does_not_count_prior_lookup_as_registration(self):
        data=fixture();base=0x01000000;name=base+0x2000;function=base+0x1500
        data[0x2000:0x200a]=b'_test_api\0'
        push_name=b'\x6a\xff\x68'+struct.pack('<I',name)
        lookup=push_name+b'\x56\x8b\x80\xac\x00\x00\x00\xff\xd0\xff\x90\x7c\x01\x00\x00'
        registration=(push_name+b'\x56\x8b\x80\xac\x00\x00\x00\xff\xd0'
            +b'\x6a\x00\x68'+struct.pack('<I',function)
            +b'\x56\x8b\x80\x98\x00\x00\x00\xff\xd0\xff\x90\x70\x01\x00\x00')
        data[0x1000:0x1000+len(lookup+registration)]=lookup+registration
        with tempfile.TemporaryDirectory() as root:
            path=Path(root)/'01000000_test.avs';path.write_bytes(data);rows=scan(path)
        self.assertEqual(len(rows),1)
        self.assertEqual(rows[0]['name'],'_test_api')
        self.assertEqual(rows[0]['function'],f'{function:08x}')
        self.assertEqual(rows[0]['registration'],f'{base+0x1000+len(lookup)+2:08x}')


if __name__=='__main__':unittest.main()
