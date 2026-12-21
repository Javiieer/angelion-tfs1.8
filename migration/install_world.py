#!/usr/bin/env python3
"""Materialize the verified Angelion ClientID world without replacing existing files."""
import argparse
import hashlib
import lzma
from pathlib import Path
import shutil
import tempfile

CATALOG = "fbba97522dc39cc927a765c4d7ea916df29c9f3cf49a652e1402956904f0c45e"
MAP_ARCHIVE = "1d1e7fcd174628c27f40e0d4c7149c2253e163d5c249b1ed48bdec5a6fe9a4e6"
WORLD = {
    "Angelion-ClientID.otbm": "e57545554e12e83bbc7da1a6ab88e957b100a6755e80febb477880990c83e3bc",
    "spawn.xml": "b3a4c4239b51d3745be9c0e78356544a59fcf4454c3275a74071e81eaceaec82",
    "house.xml": "1dc691f784ecf74e408b2252d25500a127c16dd2b1ec67e57e7729675d2898ff",
}
MAP_BYTES = 95_417_258


def digest(path):
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def physical(path):
    return not path.is_symlink() and not getattr(path, "is_junction", lambda: False)()


def verified(path, expected):
    if not physical(path) or not path.is_file() or digest(path) != expected:
        raise ValueError(f"Archivo inesperado, ausente o alterado: {path}")


def materialize(root):
    root = root.resolve(strict=True)
    for sub in ("artifacts", "data", "data/items", "data/world"):
        path = root / sub
        if not physical(path) or not path.is_dir():
            raise ValueError(f"Directorio inesperado: {path}")
    verified(root / "data/items/items.otb", CATALOG)
    archive = root / "artifacts/Angelion-ClientID.otbm.xz"
    verified(archive, MAP_ARCHIVE)
    for name in ("spawn.xml", "house.xml"):
        verified(root / "artifacts" / name, WORLD[name])
    output = root / "data/world"
    missing = []
    for name, expected in WORLD.items():
        path = output / name
        if path.exists() or not physical(path):
            verified(path, expected)
        else:
            missing.append(name)
    if not missing:
        return 0

    created = []
    try:
        for name in missing:
            source = root / "artifacts" / name
            with tempfile.TemporaryFile() as buffer:
                if name.endswith(".otbm"):
                    total = 0
                    with lzma.open(archive, "rb") as stream:
                        while chunk := stream.read(1024 * 1024):
                            total += len(chunk)
                            if total > MAP_BYTES:
                                raise ValueError("El mapa supera el tamaño esperado")
                            buffer.write(chunk)
                    if total != MAP_BYTES:
                        raise ValueError("Tamaño del mapa inesperado")
                else:
                    with source.open("rb") as stream:
                        shutil.copyfileobj(stream, buffer)
                buffer.seek(0)
                if hashlib.file_digest(buffer, "sha256").hexdigest() != WORLD[name]:
                    raise ValueError(f"No coincide el SHA-256 de {name}")
                buffer.seek(0)
                target = output / name
                with target.open("xb") as handle:
                    created.append(target)
                    shutil.copyfileobj(buffer, handle)
    except Exception:
        for path in reversed(created):
            path.unlink(missing_ok=True)
        raise
    return len(created)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    try:
        count = materialize(args.root)
    except (OSError, ValueError, lzma.LZMAError) as error:
        parser.exit(1, f"Verificación fallida: {error}\n")
    print(f"Mundo Angelion ClientID verificado ({count} archivos nuevos).")


if __name__ == "__main__":
    main()
