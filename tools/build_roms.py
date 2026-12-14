"""Build EmDav Sega X Board images locally from user-supplied ZIP files. GPL-3.0."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile, BadZipFile


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('directory', type=Path, help='folder of individual game ZIP files')
    cli.add_argument('--out', type=Path, help='write only to this custom folder instead of both Pocket menus')
    cli.add_argument('--game', help='one output name without .rom')
    args = cli.parse_args()
    manifest = json.loads(Path(__file__).with_name('games.json').read_text(encoding='utf8'))
    if args.game and args.game not in manifest:
        cli.error('Choose one of ' + ', '.join(manifest))
    if not args.directory.is_dir():
        cli.error('Game archive directory not found')
    wanted = {(size, crc) for g in manifest.values() for r in g['regions']
              for _, size, crc in r['chips']}
    pool = {}
    for path in sorted(args.directory.iterdir()):
        if not path.is_file() or path.suffix.lower() != '.zip':
            continue
        try:
            with ZipFile(path) as archive:
                for item in archive.infolist():
                    key = item.file_size, f'{item.CRC:08x}'
                    if key in wanted and key not in pool:
                        pool[key] = archive.read(item)
        except (OSError, BadZipFile, RuntimeError) as error:
            print(path.name, error)
    made = failures = 0
    for name, game in manifest.items():
        if args.game and name != args.game:
            continue
        chips = [c for r in game['regions'] for c in r['chips']]
        missing = [n for n, size, crc in chips if (size, crc) not in pool]
        if missing:
            if args.game or len(missing) != len(chips):
                print(name, 'missing', ', '.join(missing))
            continue
        data = bytearray.fromhex(game['header'])
        for region in game['regions']:
            width = region['width']
            parts = region['chips']
            buf = bytearray()
            for i in range(0, len(parts), width):
                group = parts[i:i+width]
                chunk = bytearray(group[0][1] * width)
                for lane, (_, size, crc) in enumerate(group):
                    chunk[lane ^ int(width == 2)::width] = pool[size, crc]
                buf.extend(chunk)
            data.extend(buf.ljust(region['length'], bytes([region['fill']])))
        if hashlib.sha256(data).hexdigest() != game['sha256']:
            print(name, 'failed final SHA-256 check')
            failures += 1
            continue
        folders = [args.out] if args.out else [
            Path('Assets/segaxmulti/common'), Path('Assets') / ('sx' + name) / 'common'
        ]
        for folder in folders:
            folder.mkdir(parents=True, exist_ok=True)
            target = folder / (name + '.rom')
            if target.exists():
                if target.read_bytes() != data:
                    print('Existing file differs, skipping', target)
                    failures += 1
                    continue
            else:
                with target.open('xb') as output:
                    output.write(data)
            print('Verified', target)
            made += 1
    print(made, 'verified images')
    return int(not made or failures > 0)


if __name__ == '__main__':
    raise SystemExit(main())


