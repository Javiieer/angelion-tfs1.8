"""Prepare a bounded, reproducible assembly; never touches a running server."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PIN = json.loads((ROOT / "upstream.json").read_text("utf-8"))
DROP_SUFFIXES = {".exe", ".dll", ".pem", ".key", ".pfx", ".p12", ".s3db", ".sqlite", ".sqlite3", ".db"}


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], check=True, text=True, stdout=subprocess.PIPE).stdout


def get_source(folder, pin):
    if not folder.exists():
        folder.mkdir(parents=True)
        git(folder, "init", "--quiet")
        git(folder, "fetch", "--quiet", "--depth=1", pin["url"], pin["commit"])
        git(folder, "checkout", "--quiet", "--detach", pin["commit"])
    if git(folder, "rev-parse", "HEAD").strip() != pin["commit"]:
        raise ValueError(f"Revisión inesperada: {folder}")
    if git(folder, "status", "--porcelain", "--untracked-files=no"):
        raise ValueError(f"Fuente modificada: {folder}")
    return folder


def copy_engine(engine, output, angelion_scripts=False):
    # Copy tracked regular files only, never upstream credentials or executables.
    for name in git(engine, "ls-files", "-z").split("\x00"):
        if not name:
            continue
        rel = Path(name)
        # XML NPCs have lower lookup priority than the engine's example Lua NPCs.
        if angelion_scripts and rel.parts[:3] == ('data', 'npc', 'lua'):
            continue
        if rel.suffix.lower() in DROP_SUFFIXES or rel.name == "config.lua":
            continue
        orig = engine / rel
        if not orig.is_file() or orig.is_symlink():
            continue
        dest = output / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(orig, dest)


def replace_value(source, name, lua_literal):
    updated, n = re.subn(rf"(?m)^({re.escape(name)}\s*=\s*)[^\r\n]*", lambda m: m[1] + lua_literal, source)
    if n != 1:
        raise ValueError(f"El motor no declaró exactamente un valor {name}")
    return updated


def configure(output):
    cfg = (output / "config.lua.dist").read_text("utf-8")
    # Example config, not loaded until the tester explicitly installs it.
    for key, value in {
        "mapName": '"Angelion-ClientID"',
        "ip": '"127.0.0.1"',
        "bindOnlyGlobalAddress": "true",
        "mysqlHost": '"127.0.0.1"',
        "mysqlUser": '"angelion_qa"',
        "mysqlPass": '"REEMPLAZAR_CON_CREDENCIAL_QA"',
        "mysqlDatabase": '"angelion_tfs_qa"',
        "loginProtocolPort": "17171",
        "gameProtocolPort": "17172",
        "statusProtocolPort": "17171",
        "serverName": '"Angelion TFS 1.8 QA"',
    }.items():
        cfg = replace_value(cfg, key, value)
    (output / "config.angelion-qa.lua.dist").write_text(cfg, encoding="utf-8")


def sources(work, engine_override, donor_override):
    work.mkdir(parents=True,exist_ok=True)
    return (
        get_source(engine_override.resolve() if engine_override else work / "engine", PIN["engine"]),
        get_source(donor_override.resolve() if donor_override else work / "donor", PIN["datapack"]),
    )


def assemble_map(donor, output, report):
    world = output / "data" / "world"
    src = donor / "data" / "world"
    converter = ROOT / "migration" / "convert_otbm_clientid.py"
    target_otb = output / "data" / "items" / "items.otb"
    subprocess.run([
        sys.executable, str(converter),
        "--map", str(src / "World.otbm"),
        "--source-otb", str(donor / "data" / "items" / "items.otb"),
        "--target-otb", str(target_otb),
        "--report", str(report / "map-clientid.json"),
        "--output", str(world / "Angelion-ClientID.otbm"),
    ], check=True)
    # The OTBM carries these exact names; preserving them preserves the references.
    for name in ("spawn.xml", "house.xml"):
        shutil.copy2(src / name, world / name)


def stage_original(donor, output):
    original = output / "original-giorox"
    allowed_suffixes = {".lua", ".xml", ".otb"}
    for name in git(donor, "ls-files", "-z", "--", "data", "mods").split("\x00"):
        if not name:
            continue
        rel = Path(name)
        if rel.suffix.lower() not in allowed_suffixes or "logs" in rel.parts:
            continue
        orig = donor / rel
        if not orig.is_file() or orig.is_symlink():
            continue
        dest = original / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(orig, dest)
    # Preserve the original native quest journal in the active datapack.
    shutil.copy2(donor / "data" / "XML" / "quests.xml", output / "data" / "XML" / "quests.xml")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--output", type=Path, required=True, help="Nueva carpeta, no existente")
    ap.add_argument("--work", type=Path, default=ROOT / ".work")
    ap.add_argument("--engine", type=Path, help="Checkout limpio, verificado contra upstream.json")
    ap.add_argument("--donor", type=Path, help="Checkout limpio, verificado contra upstream.json")
    ap.add_argument("--engine-only", action="store_true", help="Verifica la preparación del motor sin convertir el mapa")
    ap.add_argument('--angelion-scripts', action='store_true', help='Activar el lote de scripts QA en el ensamblado nuevo')
    args = ap.parse_args()
    if args.engine_only and args.angelion_scripts:
        ap.error('--angelion-scripts requiere el mapa Angelion')
    out = args.output.resolve()
    if out.exists():
        ap.error("La carpeta de salida ya existe; no se sobrescribió.")
    engine, donor = sources(args.work.resolve(), args.engine, args.donor)
    if any(base == out or base in out.parents for base in (engine, donor)):
        ap.error("La salida no puede quedar dentro de ninguna fuente.")
    out.mkdir(parents=True)
    copy_engine(engine, out, args.angelion_scripts)
    configure(out)
    licenses = out / "licenses"
    licenses.mkdir(exist_ok=True)
    for key, repo in (("engine", engine), ("datapack", donor)):
        shutil.copy2(repo / PIN[key]["license_file"], licenses / f"{key}.txt")
    if not args.engine_only:
        report = out / "migration-report"
        report.mkdir()
        assemble_map(donor, out, report)
        stage_original(donor, out)
        if args.angelion_scripts:
            from angelion import Port
            from check_angelion import check
            import hashlib
            world = out/'data/world/Angelion-ClientID.otbm'
            expected = json.loads((ROOT/'qa/actions-movements/actions-stage2-evidence.json').read_text('utf8'))['map_sha']
            if hashlib.sha256(world.read_bytes()).hexdigest() != expected:
                raise ValueError('Mapa distinto al índice de Angelion')
            overlay = report/'angelion'
            overlay.mkdir()
            Port(overlay, engine/'data').build()
            check(overlay)
            (out/'data/npc/lua').mkdir(exist_ok=True)
            shutil.copytree(overlay/'data', out/'data', dirs_exist_ok=True)
            config = out/'config.angelion-qa.lua.dist'
            config.write_text(replace_value(config.read_text('utf8'), 'npcSystem', '"tfs"'), 'utf8')
    print(f"{'Base TFS' if args.engine_only else 'Candidato de migración'} preparado: {out}")
    if not args.engine_only:
        print("El datapack original está en original-giorox; no se activa Lua legacy automáticamente.")


if __name__ == "__main__":
    main()
