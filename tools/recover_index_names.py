#!/usr/bin/env python3
"""Recover hashed asset paths from mounted directory .index files (no game data included)."""
import argparse
import csv
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath


def fnv(path):
    value = 0x811c9dc5
    for byte in path.encode('utf-8'):
        value = ((value ^ byte) * 0x1000193) & 0xffffffff
    return f'{value:08x}'


def safe_path(name):
    name = name.replace('\\', '/')
    parts = name.split('/')
    if not name or any(p in ('', '.', '..') for p in parts) or ':' in name or '\x00' in name:
        raise ValueError(f'unsafe resource path: {name!r}')
    return name


def plan(root):
    summary = json.loads((root / 'manifest.json').read_text())
    packages = {name: json.loads((root / name / 'manifest.json').read_text()) for name in summary['archives']}
    candidates, pending, visited, indexes = {}, set(), set(), []
    def add(name):
        name = safe_path(name)
        candidates.setdefault(fnv(name), set()).add(name)
        parts = PurePosixPath(name).parts
        pending.update('/'.join(parts[:i]) for i in range(1, len(parts)))
    for package in packages.values():
        for row in package['entries']:
            if row.get('name'):
                add(row['name'])
    pending.update(('data', 'lib'))
    while pending:
        directory = min(pending); pending.remove(directory)
        if directory in visited:
            continue
        visited.add(directory)
        index_name = directory + '/.index'
        row = summary['effective'].get(fnv(index_name))
        if row is None:
            continue
        raw = (root / row['package'] / row['file']).read_bytes()
        if hashlib.sha256(raw).hexdigest() != row['sha256']:
            raise ValueError(f'index checksum mismatch: {index_name}')
        add(index_name)
        count = 0
        for fields in csv.reader(io.StringIO(raw.decode('utf-8-sig')), strict=True):
            if not fields:
                continue
            if len(fields) != 2:
                raise ValueError(f'malformed index row in {index_name}: {fields!r}')
            name, attributes = fields
            if '/' in name or '\\' in name:
                raise ValueError(f'index filename contains a separator: {index_name}: {name!r}')
            full = safe_path(directory + '/' + name)
            flags = int(attributes, 10)
            if flags & 0x10:
                pending.add(full)
            else:
                add(full)
            count += 1
        indexes.append({'name': index_name, 'entries': count, 'hash': row['hash']})
    collisions = {h: sorted(names) for h, names in candidates.items() if len(names) > 1 and h in summary['effective']}
    changes = []
    for package, contents in packages.items():
        for row in contents['entries']:
            names = candidates.get(row['hash'], set())
            if not row.get('name') and len(names) == 1:
                changes.append({'package': package, 'hash': row['hash'], 'old': row['file'], 'name': next(iter(names)), 'sha256': row['sha256'], 'size': row['size']})
    report = {'indexes': indexes, 'index_count': len(indexes), 'visited_directories': len(visited),
              'named_before': sum('name' in row for p in packages.values() for row in p['entries']),
              'recovered_entries': len(changes), 'recovered_hashes': len({r['hash'] for r in changes}),
              'collisions': collisions, 'changes': changes}
    return summary, packages, report


def apply(root, summary, packages, report):
    # Preflight every alias before any mutation; retain old files for prior reports and reruns.
    for change in report['changes']:
        source = root / change['package'] / change['old']
        target = root / change['package'] / change['name']
        for path in (source, target) if target.exists() else (source,):
            data = path.read_bytes()
            if len(data) != change['size'] or hashlib.sha256(data).hexdigest() != change['sha256']:
                raise ValueError(f'asset checksum/alias conflict: {path}')
    by_key = {(r['package'], r['hash']): r for r in report['changes']}
    for (package, key), change in by_key.items():
        source = root / package / change['old']; target = root / package / change['name']
        target.parent.mkdir(parents=True, exist_ok=True)
        if not target.exists():
            os.link(source, target)
        for row in packages[package]['entries']:
            if row['hash'] == key:
                row.update(name=change['name'], file=change['name'], name_evidence='directory-index')
        effective = summary['effective'][key]
        if effective['package'] == package:
            effective.update(name=change['name'], file=change['name'], name_evidence='directory-index')
    summary['named_entries'] = sum('name' in row for p in packages.values() for row in p['entries'])
    def save(path, contents):
        temporary = path.with_suffix('.json.tmp')
        temporary.write_text(json.dumps(contents, ensure_ascii=True, indent=2) + '\n')
        temporary.replace(path)
    for name, contents in packages.items():
        save(root / name / 'manifest.json', contents)
    save(root / 'manifest.json', summary)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--apply', action='store_true', help='create verified aliases and update manifests; retain original files')
    parser.add_argument('--report', type=Path)
    args = parser.parse_args()
    root = args.directory.resolve()
    summary, packages, report = plan(root)
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps(report, ensure_ascii=True, indent=2) + '\n')
    if args.apply:
        apply(root, summary, packages, report)
    print(json.dumps({k: v for k, v in report.items() if k not in ('indexes', 'changes')}, indent=2))


if __name__ == '__main__':
    main()
