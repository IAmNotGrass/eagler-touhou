#!/usr/bin/env python3
"""Prepare a checksum-pinned Arch x86_64 SPIRV-Cross CLI under work/vendor."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import urllib.request

PACKAGE='spirv-cross-1.4.357.0-1-x86_64.pkg.tar.zst'
SHA256='ccb3e474e23065ce3b74dfa73392dae60132fb0ab8f19ee9af71a530abfa08f1'
URL=f'https://archive.archlinux.org/packages/s/spirv-cross/{PACKAGE}'


def main():
    project=Path(__file__).resolve().parent.parent
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--vendor',type=Path,default=project/'work/vendor')
    args=parser.parse_args();vendor=args.vendor.resolve();vendor.mkdir(parents=True,exist_ok=True)
    archive=vendor/PACKAGE
    if not archive.exists():
        temporary=archive.with_suffix('.partial')
        with urllib.request.urlopen(URL,timeout=45) as response,temporary.open('wb') as output:
            while block:=response.read(1024*1024):output.write(block)
        temporary.replace(archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest()!=SHA256:raise ValueError('SPIRV-Cross archive checksum mismatch')
    root=vendor/'spirv-cross';root.mkdir(exist_ok=True)
    subprocess.run(['bsdtar','-xf',str(archive),'-C',str(root)],check=True)
    print(f'VERIFIED {PACKAGE} {SHA256}; binary={root/"usr/bin/spirv-cross"}')


if __name__=='__main__':main()
