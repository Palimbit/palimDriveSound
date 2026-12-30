# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 rtzor (Palimbit). See LICENSE.
"""Follow the reviewed-hash chain across the 2026-11-19 identifier rename.

Earlier intake and maintenance records keep their original paths and hashes.
This module maps such an entry to the current file and proves that every
mechanically renamed file differs from its predecessor only by the recorded
identifier substitutions. Later changes are recorded in
verification/changes-*.json, each file with its hash before and after; the
chain continues through them. No hardware access.
"""
import hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
RECORD=ROOT/'verification/rename-20261119.json'
def digest(data):return hashlib.sha256(data).hexdigest()
def load():return json.loads(RECORD.read_text(encoding='utf-8'))
def later_records():
    """Change records written after the rename, oldest first."""
    return [json.loads(p.read_text(encoding='utf-8')) for p in sorted((ROOT/'verification').glob('changes-*.json'))]
def advance(path,sha,records=None):
    """Carry a reviewed hash through the later change records."""
    for r in later_records() if records is None else records:
        item=r['files'].get(path)
        if item is None:continue
        if item['before_sha256']!=sha:raise ValueError('Change record does not continue reviewed hash: '+path)
        sha=item['after_sha256']
    return sha
def verify_changes(records=None):
    """Every file named by a change record holds its last recorded hash, and
    each record starts where the previous one for that file ended."""
    records=later_records() if records is None else records;last={}
    for r in records:
        for name,item in r['files'].items():
            p=Path(name)
            if p.is_absolute() or '..' in p.parts:raise ValueError('Non-relative change path')
            if name in last and item['before_sha256']!=last[name]:raise ValueError('Change records do not chain: '+name)
            last[name]=item['after_sha256']
    for name,sha in last.items():
        if sha is None:
            if (ROOT/name).exists():raise ValueError('Removed file still present: '+name)
        elif digest((ROOT/name).read_bytes())!=sha:raise ValueError('Changed source differs from its record: '+name)
    return len(last)
def follow(path,expected,record=None):
    """Return the current (path, sha256) for an earlier reviewed path/hash."""
    record=record or load()
    for current,item in record['files'].items():
        if item['previous_path']!=path:continue
        if expected!=item['before_sha256']:raise ValueError('Rename record does not continue reviewed hash: '+path)
        return current,item['after_sha256']
    return path,expected
def restore(data,record):
    """Undo the recorded substitutions, yielding the pre-rename bytes."""
    for old,new in reversed(record['substitutions']):data=data.replace(new.encode(),old.encode())
    return data
def verify(record=None):
    record=record or load();mechanical=0;continued=0;later=later_records()
    for current,item in record['files'].items():
        p=Path(current)
        if p.is_absolute() or '..' in p.parts:raise ValueError('Non-relative rename path')
        data=(ROOT/p).read_bytes()
        if digest(data)!=advance(current,item['after_sha256'],later):raise ValueError('Renamed source changed: '+current)
        if digest(data)!=item['after_sha256']:
            continued+=1;continue
        if item['previous_path']!=current and (ROOT/item['previous_path']).exists():
            raise ValueError('Superseded path still present: '+item['previous_path'])
        if item['kind']=='identifier-substitution':
            if digest(restore(data,record))!=item['before_sha256']:
                raise ValueError('Not a pure identifier substitution: '+current)
            mechanical+=1
    for name,item in record['removed'].items():
        if (ROOT/name).exists():raise ValueError('Removed file still present: '+name)
    for name,expected in record['historical_records_sha256'].items():
        if digest((ROOT/name).read_bytes())!=advance(name,expected,later):raise ValueError('Historical record changed: '+name)
    return {'files':len(record['files']),'identifier_substitution_proven':mechanical,
            'continued_by_later_records':continued,'changed_files_recorded':verify_changes(later),
            'historical_records_unchanged_or_recorded':len(record['historical_records_sha256'])}
if __name__=='__main__':print(json.dumps(dict(verify(),passed=True)))
