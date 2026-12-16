"""Author an indexed world-stream@0.1 pack. The VXL package embeds assets/world.json."""
from array import array
from hashlib import sha256
from pathlib import Path
import json
import re
import struct
import sys
import tempfile
import zlib


def pack(project, world_id, count, pages, assign=None, *, revision=1, grouped=False):
    """IDs 1..count address reusable bytes pages. assign(id) returns a zero-based page number.

    Omit assign for cyclic mapping with no per-region directory. Explicit mappings support
    sharing too. Only first occurrences of byte-identical payloads are stored.
    With grouped=True each page is a list of (kind, bytes) where kind is
    data, mesh or finish. Slot numbers in the game start at 1.
    """
    if not re.fullmatch(r'[a-z0-9][a-z0-9_-]{0,62}', world_id):
        raise ValueError('world_id must be 1..63 lowercase letters, digits, underscores or hyphens')
    if not isinstance(count, int) or not 1 <= count <= 0x7fff_ffff:
        raise ValueError('count must be in 1..2147483647')
    if not isinstance(revision, int) or not 1 <= revision < 2**32:
        raise ValueError('revision must be a positive u32')
    project = Path(project)
    (project / 'assets').mkdir(parents=True, exist_ok=True)
    index = project / 'assets/world.json'
    archive = project / 'world.vxw'
    unique, lookup, original = [], {}, []
    # Spool data without retaining every unique page in the authoring process.
    with tempfile.TemporaryFile() as data:
        for page in pages:
            raw, slots = 0, 0
            if grouped:
                group=bytearray()
                for kind,payload in page:
                    if kind not in ("data","mesh","finish") or not isinstance(payload,(bytes,bytearray)) or not payload:
                        raise ValueError("invalid world slot")
                    if slots>=32 or len(group)+5+len(payload)>16*1024*1024:
                        raise ValueError("world group exceeds 32 slots or 16 MiB")
                    group.extend(struct.pack("<BI",("data","mesh","finish").index(kind),len(payload)))
                    group.extend(payload)
                    slots+=1
                if not slots:
                    raise ValueError("empty world group")
                raw=len(group)
                page=zlib.compress(group,5)
            if not isinstance(page, (bytes, bytearray, memoryview)) or not 1 <= len(page) <= 16*1024*1024:
                raise ValueError('each page must be 1 byte to 16 MiB')
            digest = sha256(page).digest()
            if digest not in lookup:
                lookup[digest] = len(unique)
                unique.append((len(page), digest, raw, slots))
                data.write(page)
            original.append(lookup[digest])
        if not original:
            raise ValueError('supply at least one page')
        explicit = assign is not None or len(original) != len(unique)
        n = len(unique)
        directory = bytearray(struct.pack('<4sIII', b'VXW2' if grouped else b'VXW1', count, n, int(explicit)))
        offset = 16 + n*(52 if grouped else 44) + (4*count if explicit else 0)
        if offset > 256*1024*1024:
            raise ValueError('directory exceeds 256 MiB, use a cyclic mapping or coarser pages')
        for length, digest, raw, slots in unique:
            directory.extend(struct.pack('<QI32s', offset, length, digest))
            if grouped:
                directory.extend(struct.pack("<II",raw,slots))
            offset += length
        if explicit:
            mapping = array('I')
            for region in range(1, count+1):
                value = assign(region) if assign else (region-1) % len(original)
                if not isinstance(value, int) or not 0 <= value < len(original):
                    raise ValueError(f'bad page index for region {region}')
                mapping.append(original[value])
            if sys.byteorder != 'little':
                mapping.byteswap()
            directory.extend(mapping.tobytes())
        metadata = dict(world_id=world_id, revision=revision, directory_bytes=len(directory),
                        directory_sha256=sha256(directory).hexdigest(), pack_bytes=offset)
        with tempfile.TemporaryDirectory(dir=project) as temp:
            pending = Path(temp) / 'world.vxw'
            with pending.open('wb') as f:
                f.write(directory)
                data.seek(0)
                while block := data.read(1024*1024):
                    f.write(block)
                assert f.tell() == offset
            descriptor = Path(temp) / 'world.json'
            descriptor.write_text(json.dumps(metadata, indent=2)+'\n', encoding='utf8')
            pending.replace(archive)
            descriptor.replace(index)
    return metadata


if __name__ == '__main__':
    import argparse
    p = argparse.ArgumentParser(description='Pack an ordered cyclic list of immutable region files.')
    p.add_argument('project', type=Path)
    p.add_argument('world_id')
    p.add_argument('count', type=int)
    p.add_argument('pages', nargs='+', type=Path)
    p.add_argument('--revision', type=int, default=1)
    args = p.parse_args()
    print(pack(args.project, args.world_id, args.count, (v.read_bytes() for v in args.pages),
               revision=args.revision))
