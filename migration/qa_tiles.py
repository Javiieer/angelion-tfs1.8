"""Extract tiles at script coordinates and around UID/AID anchors from the verified map."""
import json, lzma, re, struct, zipfile
from angelion import ROOT, INDEX, write
from convert_otbm_clientid import nodes, tileslots, read16


def targets():
    points = {tuple(pos) for index in INDEX.values() for group in index.values() for pos, item in group}
    with zipfile.ZipFile(ROOT/'artifacts/datapack-original.zip') as archive:
        for path in archive.namelist():
            if path.endswith('.lua'):
                text = archive.read(path).decode('latin1')
                points.update(tuple(map(int,m)) for m in re.findall(
                    r'(?<!\d)(3\d{4})\s*,\s*(?:y\s*=\s*)?(3\d{4})\s*,\s*(?:z\s*=\s*)?(\d{1,2})\b',text,re.I))
    return { (x+dx,y+dy,z) for x,y,z in points for dx in (-1,0,1) for dy in (-1,0,1) }


if __name__ == '__main__':
    wanted = targets()
    area = current = None
    tiles = {}
    for m, depth, t, p in nodes(lzma.decompress((ROOT/'artifacts/Angelion-ClientID.otbm.xz').read_bytes())):
        if t == 4:
            area = struct.unpack('<HHB',p)
        elif t in (5,14):
            pos = area[0]+p[0],area[1]+p[1],area[2]
            current = None
            if pos in wanted:
                current = [read16(p,i) for i in tileslots(t,p)]
                tiles[','.join(map(str,pos))] = current
        elif current is not None and t==6 and depth==5:
            current.append(read16(p,0))
    write(ROOT/'docs/tiles-qa.json',json.dumps(tiles, separators=(',',':')))
    print(len(tiles), 'tiles')
