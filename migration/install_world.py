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
# Explicit opt-in output; WORLD remains the immutable original input profile.
YALAHAR_SPAWN_OUTPUT = "4d267ca33ac7da74917fded11f86458a284ed76a59956f3c496742e3b6602c10"


def digest(path):
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def physical(path):
    return not path.is_symlink() and not getattr(path, "is_junction", lambda: False)()


def verified(path, expected):
    if not physical(path) or not path.is_file() or digest(path) != expected:
        raise ValueError(f"Archivo inesperado, ausente o alterado: {path}")


def _yalahar_spawn_bytes(source):
    # Optional dependency; the default profile does not import the generator.
    from apply_yalahar_spawns import generate
    return generate(source.read_bytes())


def materialize(root, yalahar_spawns=False):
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
    # Only the selected output hash changes; all upstream source hashes above
    # still require the original artifacts, never a previously generated overlay.
    output_world = dict(WORLD)
    if yalahar_spawns:
        output_world["spawn.xml"] = YALAHAR_SPAWN_OUTPUT
    missing = []
    for name, expected in output_world.items():
        path = output / name
        if path.exists() or not physical(path):
            if name == "spawn.xml" and physical(path) and path.is_file():
                current = digest(path)
                other = WORLD["spawn.xml"] if yalahar_spawns else YALAHAR_SPAWN_OUTPUT
                if current == other and current != expected:
                    raise ValueError(
                        "spawn.xml pertenece al perfil contrario (original/--yalahar-spawns). "
                        "No se reemplazará. Selecciona el perfil correspondiente o prepara "
                        "un directorio nuevo con los artifacts originales."
                    )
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
                elif name == "spawn.xml" and yalahar_spawns:
                    # Recheck the pinned source even after preflight.
                    verified(source, WORLD[name])
                    buffer.write(_yalahar_spawn_bytes(source))
                else:
                    with source.open("rb") as stream:
                        shutil.copyfileobj(stream, buffer)
                buffer.seek(0)
                if hashlib.file_digest(buffer, "sha256").hexdigest() != output_world[name]:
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
    parser.add_argument(
        "--yalahar-spawns", action="store_true",
        help="Perfil optativo: añade únicamente Azerus y Palimuth en coordenadas de referencia provisionales; no reemplaza archivos existentes.",
    )
    args = parser.parse_args()
    try:
        count = materialize(args.root, yalahar_spawns=args.yalahar_spawns)
    except (OSError, ValueError, lzma.LZMAError) as error:
        parser.exit(1, f"Verificación fallida: {error}\n")
    if args.yalahar_spawns:
        print(f"Mundo Angelion ClientID con spawns Yalahar provisionales verificado ({count} archivos nuevos).")
    else:
        print(f"Mundo Angelion ClientID verificado ({count} archivos nuevos).")


if __name__ == "__main__":
    main()
