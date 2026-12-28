#!/usr/bin/env python3
"""Generate opt-in Yalahar NPC spawn overlay, preserving every original byte before closing root."""
import argparse,hashlib,os
from pathlib import Path
import xml.etree.ElementTree as ET

BASE_SHA="b3a4c4239b51d3745be9c0e78356544a59fcf4454c3275a74071e81eaceaec82"
OUTPUT_SHA="4d267ca33ac7da74917fded11f86458a284ed76a59956f3c496742e3b6602c10"
CLOSING=b'</spawns>\n'
BLOCKS=b'  <!-- Provisional reference, native approach QA v273; not historical 8.60 proof: https://www.tibiawiki.com.br/wiki/Yalahari_%28NPC%29 -->\n  <spawn centerx="32801" centery="31188" centerz="7" radius="0">\n    <npc name="Azerus" x="0" y="0" z="7" spawntime="60"/>\n  </spawn>\n  <!-- Provisional individual entry, native approach QA v273; not historical 8.60 proof: https://tibiawiki.com.br/wiki/Palimuth -->\n  <spawn centerx="32803" centery="31223" centerz="7" radius="0">\n    <npc name="Palimuth" x="0" y="0" z="7" spawntime="60"/>\n  </spawn>\n'
TARGETS={'azerus':(32801,31188,7),'palimuth':(32803,31223,7)}
def sha(data):return hashlib.sha256(data).hexdigest()
def verify_tree(data,overlaid):
 root=ET.fromstring(data)
 if root.tag!='spawns':raise ValueError('unexpected root')
 if len(root)!=(21229 if overlaid else 21227):raise ValueError('unexpected spawn record count')
 if sum(1 for _ in root.iter('npc'))!=(598 if overlaid else 596):raise ValueError('unexpected NPC count')
 names={k:[] for k in TARGETS}
 for sp in root:
  x,y,z=(int(sp.get(k)) for k in ('centerx','centery','centerz'))
  for n in sp:
   name=n.get('name','').casefold()
   pos=(x+int(n.get('x','0')),y+int(n.get('y','0')),int(n.get('z',z)))
   if n.tag=='npc' and name in TARGETS:names[name].append(pos)
   if pos in TARGETS.values() and not (overlaid and n.tag=='npc' and name in TARGETS and pos==TARGETS[name]):
    raise ValueError(f'conflicting spawn at {pos}')
 for name,p in TARGETS.items():
  if names[name]!=([p] if overlaid else []):raise ValueError(f'NPC missing/duplicate {name}')
 return root
def generate(data):
 digest=sha(data)
 if digest==OUTPUT_SHA:
  verify_tree(data,True);return data
 if digest!=BASE_SHA:raise ValueError('unrecognized source SHA256; no output written')
 verify_tree(data,False)
 if not data.endswith(CLOSING) or data.count(CLOSING)!=1:raise ValueError('unexpected root ending')
 out=data[:-len(CLOSING)]+BLOCKS+CLOSING
 if sha(out)!=OUTPUT_SHA:raise ValueError('unexpected generated SHA256')
 verify_tree(out,True)
 return out
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('--source',type=Path,required=True);p.add_argument('--output',type=Path,required=True)
 a=p.parse_args()
 try:
  if a.source.resolve()==a.output.resolve():raise ValueError('source/output must differ')
  if a.source.is_symlink() or a.output.is_symlink():raise ValueError('symlinks not accepted')
  out=generate(a.source.read_bytes())
  if a.output.exists():
   if not a.output.is_file() or a.output.read_bytes()!=out:raise ValueError('existing output differs; not overwritten')
   print('Already present, unchanged:',OUTPUT_SHA);return 0
  # Exclusive creation, no replacement; any incomplete result is removed.
  with a.output.open('xb') as f:
   try:f.write(out);f.flush();os.fsync(f.fileno())
   except BaseException:
    f.close();a.output.unlink(missing_ok=True);raise
  print('New opt-in overlay:',OUTPUT_SHA);return 0
 except (OSError,ValueError,ET.ParseError) as e:
  p.exit(1,f'REJECTED: {e}\n')
if __name__=='__main__':raise SystemExit(main())
