"""Historical Windows extent encoding versus upstream absolute VBND bounds."""
import struct
import tempfile
import unittest
from pathlib import Path
if __package__:
    from .rectrace import read_replay, encode_replay, encode_vbnd, crc32, lz4_decompress, ReplayError
else:
    from rectrace import read_replay, encode_replay, encode_vbnd, crc32, lz4_decompress, ReplayError


class BoundsCompatibility(unittest.TestCase):
    rows=[(60,1,0xfffffff0,40,0xffffffec,100),(120,3,200,400,20,40)]

    def replay(self,payload,before_sync,flags=4):
        data=bytearray(b'TH175RPL'+struct.pack('<I',2))
        def chunk(tag,body):data.extend(tag+struct.pack('<I',len(body))+body)
        chunk(b'INFO',struct.pack('<IIII6H',4,255,120,flags,2026,12,11,0,0,0))
        if before_sync:chunk(b'VBND',payload)
        chunk(b'SYNC',struct.pack('<4I',60,2,1,2))
        if not before_sync:chunk(b'VBND',payload)
        chunk(b'END ',struct.pack('<I',crc32(data)))
        return bytes(data)

    def decode(self,data):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/'test.rpy';p.write_bytes(data);return read_replay(p)

    def test_all_dialects_and_uncompressed_legacy(self):
        values=[('i',v-(1<<32) if v>>31 else v) for row in self.rows for v in (row[0],0,*row[1:])]
        # -16..40 and -20..100 are extents 56 and 120 respectively.
        legacy=encode_vbnd([(60,1,0xfffffff0,56,0xffffffec,120),(120,3,200,200,20,20)])
        for payload,early,flags in [(legacy,True,4),(encode_vbnd(self.rows),False,4),
                                    (encode_vbnd(self.rows),True,4|0x20)]:
            with self.subTest(early=early,flags=flags):
                d=self.decode(self.replay(payload,early,flags))
                self.assertEqual(d['vbnd'],self.rows)
                self.assertEqual(d['streams']['_vspace_initial_bounds'],values)
        ver,n,size,codec=struct.unpack_from('<4I',legacy)
        raw=lz4_decompress(legacy[16:],size) if codec else legacy[16:]
        d=self.decode(self.replay(struct.pack('<4I',ver,n,size,0)+raw,True))
        self.assertEqual(d['vbnd'],self.rows)

    def test_invalid_initial_stream_or_raw_size(self):
        with self.assertRaises(ReplayError):
            encode_replay(dict(pins=255,frames=120,flags=4),[],[],[],[],
                          {'_vspace_initial_bounds':[('i',1)]},[1,2])
        with self.assertRaises(ReplayError):
            self.decode(self.replay(struct.pack('<4I',1,2,48,0)+bytes(47),True))

    def test_old_autoplay_encoder_api_keeps_bounds_without_duplicate_chunks(self):
        values=[('i',v-(1<<32) if v>>31 else v) for row in self.rows for v in (row[0],0,*row[1:])]
        d=self.decode(encode_replay(dict(pins=255,frames=120,flags=4),[],[],[],[],
            {'_vspace_initial_bounds':values},[1,2]))
        self.assertEqual(d['vbnd'],self.rows)
        self.assertEqual([t for t,n in d['chunks']].count('VBND'),1)


if __name__=='__main__':unittest.main()
