"""Optional, isolated delivery checks using VXL's resolver. Python 3.11+."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import tomllib

ROOT = Path(__file__).resolve().parents[2]
EXE = ROOT / "vxl.exe"


def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def manifest(path):
    if path.is_dir():
        path = path / "game.vxl.toml"
    return tomllib.loads(path.read_text(encoding="utf-8-sig"))


def mounts(args):
    """Derive explicit mount rows from a working integration manifest."""
    base = args.asset.rstrip("/") + "/"
    chosen = [row for row in manifest(args.example).get("assets", []) if row["from"].startswith(base)]
    if not chosen:
        raise ValueError(f"No mounts for {base} in {args.example}")
    targets = {row["to"]: row["from"] for row in manifest(args.into).get("assets", [])} if args.into else {}
    missing, conflict = [], []
    for row in chosen:
        src, dst = row["from"], row["to"]
        if not (args.root / "assets" / src).is_file():
            missing.append(src)
        if dst in targets:
            if targets[dst] != src:
                conflict.append(dst)
            continue
        print(f'[[assets]]\nfrom = {json.dumps(src)}\nto = {json.dumps(dst)}\n')
        targets[dst] = src
    candidates = (args.root / "assets" / base).rglob("*")
    unused = sorted(p.relative_to(args.root / "assets").as_posix() for p in candidates
                    if p.is_file() and p.suffix.lower() in {".luau", ".ogg", ".wav", ".opus", ".png", ".svg", ".json"})
    print(json.dumps(dict(missing=missing, conflicts=conflict,
                          unmounted=sorted(set(unused) - set(targets.values())))), file=sys.stderr)
    if missing or conflict:
        raise ValueError("Review unresolved mounts")


def check(args):
    src, dest = args.project.resolve(), args.output.resolve()
    if dest.is_relative_to(src) or dest.exists():
        raise ValueError("Choose a new output directory outside the project")
    if args.warm_at and not args.warm_trace:
        raise ValueError("--warm-at requires --warm-trace")
    if args.warm_trace and not args.production:
        raise ValueError("--warm-trace requires --production")
    manifest(src)
    dest.mkdir(parents=True)
    report = dict(source=str(src), exe=str(args.exe), root=str(args.root), validation=args.tier,
                  baker="skipped", replays=[], status="incomplete")
    tier = [] if args.tier == "fast" else ["--prepared"]
    if args.tier == "first-tick":
        tier.append("--first-tick")

    def run(*cmd, root=args.root):
        result = subprocess.run([args.exe, "--root", root, *cmd], cwd=root, capture_output=True)
        if result.returncode:
            raise RuntimeError(f"{cmd[0]} failed. {result.stderr.decode(errors='replace')}")
        return json.loads(result.stdout)

    def validate(path, root):
        r = run("validate", path, *tier, root=root)
        return {key: r[key] for key in ("project", "ready", "phases", "preparation", "profile")}

    try:
        report["build"] = run("build-info")
        graph = run("capabilities", "--project", src)
        report["pins"] = sorted(m["pin"] for m in graph)
        run("types", src, "--output", dest / "project.d.luau")
        report["editable"] = validate(src, args.root)
        with tempfile.TemporaryDirectory(prefix="vxl-check-") as work:
            work = Path(work)
            package_src = src
            if args.bake or args.production:
                # Keep manual products. Only the native cache is regenerated.
                package_src = work / "staged"
                def ignore(path, entries):
                    return ["native"] if Path(path) == src / "assets/cooked" else []
                shutil.copytree(src, package_src, ignore=ignore)
            if args.bake:
                products = work / "products"
                result = run("baker", products, "--project", package_src)
                report["baker"] = result["preparation"]
                for item in report["baker"]["products"]:
                    relative = Path(item["path"])
                    if relative.is_absolute() or ".." in relative.parts or relative.parts[:2] != ("assets", "cooked"):
                        raise ValueError(f"Invalid product path {relative}")
                    to = package_src / relative
                    to.parent.mkdir(exist_ok=True, parents=True)
                    shutil.copyfile(products / relative, to)
            package = dest / (report["editable"]["project"]["id"] + ".vxl")
            if args.production:
                opts = ["--production"]
                if args.warm_trace:
                    for trace in args.warm_trace:
                        opts.extend(["--warm-trace", trace.resolve()])
                    if args.warm_at:
                        opts.extend(["--warm-at", args.warm_at])
                    report["warm_traces_sha256"] = [sha(t) for t in args.warm_trace]
                    if len(args.warm_trace)==1:
                        report["warm_trace_sha256"] = sha(args.warm_trace[0])
                packed = run("pack", package_src, package, *opts)
                report["baker"] = packed["preparation"]
                report["production"] = {k: packed[k] for k in ("training", "warm_plan")}
            else:
                run("pack", package_src, package)
            empty = work / "empty"
            empty.mkdir()
            report["archive"] = validate(package, empty)
            project = report["archive"]["project"]
            for key in ("id", "game_api", "schema", "version", "simulation_hz"):
                if project[key] != report["editable"]["project"][key]:
                    raise ValueError(f"Package changed {key}")
            if report["pins"] != sorted(m["pin"] for m in project["capabilities"]):
                raise ValueError("Package changed resolved pins")
            report["package"] = dict(path=package.name, sha256=sha(package), bytes=package.stat().st_size)
            if any(pin.startswith("world-stream@") for pin in report["pins"]):
                sidecar = package.with_suffix(".vxw")
                if sha(sidecar) != sha(src / "world.vxw"):
                    raise ValueError("World sidecar changed during delivery")
                report["sidecar"] = dict(path=sidecar.name, sha256=sha(sidecar), bytes=sidecar.stat().st_size)
            for i, trace in enumerate(args.trace):
                trace = trace.resolve()
                stem = f"{i+1}-{trace.stem}"
                image = dest / (stem + ".png")
                opts = ["--screenshot", image] if args.capture else []
                result = run("replay", package, trace, *opts, root=empty)
                (dest / (stem + ".json")).write_text(json.dumps(result, indent=2), encoding="utf-8")
                report["replays"].append(dict(name=trace.stem, trace_sha256=sha(trace),
                    ticks=result["ticks"], checks=result["checks"], clock=result["clock_source"],
                    input=result["input_mode"], image=image.name if args.capture else "skipped"))
            if not args.trace:
                report["replays"] = "skipped"
        report["status"] = "passed"
    except Exception as error:
        report["error"] = str(error)
        raise
    finally:
        (dest / "delivery.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(dest / "delivery.json")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--exe", type=Path, default=EXE)
    steps = parser.add_subparsers(required=True)
    m = steps.add_parser("mounts", help="Print a TOML fragment and report missing or unmounted files")
    m.add_argument("example", type=Path)
    m.add_argument("asset", help="Asset prefix, e.g. shared/lyre@0.1")
    m.add_argument("--into", type=Path, help="Exclude identical rows and check conflicts with this project")
    m.set_defaults(run=mounts)
    c = steps.add_parser("check", help="Check a directory and its standalone package in fresh staging")
    c.add_argument("project", type=Path)
    c.add_argument("output", type=Path)
    c.add_argument("--tier", choices=("fast", "prepared", "first-tick"), default="prepared")
    mode = c.add_mutually_exclusive_group()
    mode.add_argument("--bake", action="store_true")
    mode.add_argument("--production", action="store_true")
    c.add_argument("--warm-trace", type=Path, action="append", help="Train production graphics, repeat for independent traces")
    c.add_argument("--warm-at", help="Additional zero-based training ticks, comma separated")
    c.add_argument("--trace", type=Path, action="append", default=[])
    c.add_argument("--capture", action="store_true")
    c.set_defaults(run=check)
    args = parser.parse_args()
    args.root, args.exe = args.root.resolve(), args.exe.resolve()
    args.run(args)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, RuntimeError) as e:
        raise SystemExit(str(e))
