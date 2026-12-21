"""Index Angelion map tiles once per build, using only the packaged ClientID map."""
from collections import Counter, defaultdict
import json
import lzma
from pathlib import Path
import struct
from convert_otbm_clientid import nodes, read16
from verify_map_structure import inspect_item_attrs


def bindings(path):
    result = dict(aid=defaultdict(list), uid=defaultdict(list), unknown_item_attr=Counter())
    for _, depth, kind, data in nodes(lzma.decompress(path.read_bytes())):
        if kind == 4:
            area = struct.unpack('<HHB', data)
        elif kind in (5, 14):
            tile = (area[0]+data[0], area[1]+data[1], area[2])
        elif kind == 6 and depth >= 5 and len(data) > 2:
            inspect_item_attrs(data, tile, read16(data), read16(data), result)
    if result.pop('unknown_item_attr'):
        raise ValueError('Atributos de mapa desconocidos')
    return {k: {str(i): [(pos, item) for pos, _, item in entries]
                for i, entries in sorted(v.items())} for k, v in result.items()}


if __name__ == '__main__':
    root = Path(__file__).resolve().parents[1]
    index = bindings(root/'artifacts/Angelion-ClientID.otbm.xz')
    (root/'docs/angelion-map.json').write_text(json.dumps(index, sort_keys=True) + '\n', 'utf-8')
    print({k: sum(map(len, v.values())) for k, v in index.items()})
