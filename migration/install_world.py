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


CURRENT_ARCHIVE = "1932c3f72a3458bcd4992031761a757b7b28a9dc906690bce715dbbfa8727f85"
CURRENT_BYTES = 95_400_529
CURRENT = {
    "Angelion-ClientID.otbm": "4e1ac1d926aeab37e18ecf420b7e89454844f6f33fa213e503bafe428a42745b",
    "spawn.xml": "eb5b3d5628ceb778cae5a814cd7176b77a759f3f03932b8201aa9c549acf66fa",
    "house.xml": "8bf6b7e9542a3fd1e6b446de032d05880eaa4f98a75976e547244452730a6cd7",
}
CURRENT_SPAWN_OUTPUT = "20b0de38397af96f6cfb14d4ac1c36615e4d6d9c2ab7e438aee671ff1335821e"


def _current_spawns(source):
    # Linux looks up the exact XML filename. Preserve the editor's formatting.
    data = source.read_bytes()
    for editor, profile in (
        ("A Ghostly Sage", "a ghostly sage"), ("Bo'Ques", "Bo'ques"),
        ("Ghost Of A Priest", "ghost of a priest"), ("Lazaran", "lazaran"),
        ("Simon The Beggar", "Simon the Beggar"), ("Ulala", "ulala"), ("Zurak", "zurak"),
    ):
        data = data.replace(f'<npc name="{editor}"'.encode(), f'<npc name="{profile}"'.encode())
    return data


def materialize(root, yalahar_spawns=False, *, original=False):
    use_current = not (original or yalahar_spawns)
    inputs = CURRENT if use_current else WORLD
    map_bytes = CURRENT_BYTES if use_current else MAP_BYTES
    root = root.resolve(strict=True)
    for sub in ("artifacts", "data", "data/items", "data/world"):
        path = root / sub
        if not physical(path) or not path.is_dir():
            raise ValueError(f"Directorio inesperado: {path}")
    verified(root / "data/items/items.otb", CATALOG)
    artifacts = root / "artifacts"
    if use_current:
        artifacts /= "current"
        if not physical(artifacts) or not artifacts.is_dir():
            raise ValueError(f"Directorio inesperado: {artifacts}")
    archive = artifacts / "Angelion-ClientID.otbm.xz"
    verified(archive, CURRENT_ARCHIVE if use_current else MAP_ARCHIVE)
    for name in ("spawn.xml", "house.xml"):
        verified(artifacts / name, inputs[name])
    output = root / "data/world"
    # Only the selected output hash changes; all upstream source hashes above
    # still require the original artifacts, never a previously generated overlay.
    output_world = dict(inputs)
    if use_current:
        output_world["spawn.xml"] = CURRENT_SPAWN_OUTPUT
    if yalahar_spawns:
        output_world["spawn.xml"] = YALAHAR_SPAWN_OUTPUT
    missing = []
    for name, expected in output_world.items():
        path = output / name
        if path.exists() or not physical(path):
            if name == "spawn.xml" and not use_current and physical(path) and path.is_file():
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
            source = artifacts / name
            with tempfile.TemporaryFile() as buffer:
                if name.endswith(".otbm"):
                    total = 0
                    with lzma.open(archive, "rb") as stream:
                        while chunk := stream.read(1024 * 1024):
                            total += len(chunk)
                            if total > map_bytes:
                                raise ValueError("El mapa supera el tamaño esperado")
                            buffer.write(chunk)
                    if total != map_bytes:
                        raise ValueError("Tamaño del mapa inesperado")
                elif name == "spawn.xml" and use_current:
                    verified(source, CURRENT[name])
                    buffer.write(_current_spawns(source))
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
    profile = parser.add_mutually_exclusive_group()
    profile.add_argument("--original", action="store_true", help="Mundo donante original para QA.")
    profile.add_argument(
        "--yalahar-spawns", action="store_true",
        help="Perfil optativo: añade únicamente Azerus y Palimuth en coordenadas de referencia provisionales; no reemplaza archivos existentes.",
    )
    args = parser.parse_args()
    try:
        count = materialize(args.root, yalahar_spawns=args.yalahar_spawns, original=args.original)
    except (OSError, ValueError, lzma.LZMAError) as error:
        parser.exit(1, f"Verificación fallida: {error}\n")
    if args.yalahar_spawns:
        print(f"Mundo Angelion ClientID con spawns Yalahar provisionales verificado ({count} archivos nuevos).")
    else:
        print(f"Mundo Angelion ClientID verificado ({count} archivos nuevos).")


if __name__ == "__main__":
    main()
