"""Local builds and checks. No Roblox account or cloud writes required."""
import argparse
import hashlib
import json
import os
import platform
import subprocess
import sys
import urllib.request
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
PLACE = BUILD / "RobloxGameFoundation.rbxlx"
TYPES = BUILD / "globalTypes.d.luau"
TYPES_REF = "03e09704c8857b662819b56eb26d813adf184731"
LUAU_REF = "0.750"
ARCHIVES = {
    "Darwin": ("macos", "e8f395aa1e9451e1d0fd24d5a4a24be98e54b525e3a38ac10ece717efe028e01"),
    "Linux": ("ubuntu", "4590dfc8af7dfcec163ab8a0947a5f90dbdca7bb5e12e2cb169dbe8f6e878cab"),
    "Windows": ("windows", "7077e26e299dd520add10d5015d67735697bfef94e7e6c314f0be0669b1a5f48"),
}


def run(*args):
    print("+", *args, flush=True)
    subprocess.run(args, check=True, cwd=ROOT)


def fetch(url, output, sha256):
    if output.exists() and hashlib.sha256(output.read_bytes()).hexdigest() == sha256:
        return
    print("Downloading", url, flush=True)
    with urllib.request.urlopen(url, timeout=45) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != sha256:
        raise SystemExit(f"Checksum mismatch for {output.name}")
    output.write_bytes(data)


def test():
    system = platform.system()
    target, digest = ARCHIVES[system]
    archive = BUILD / f"luau-{target}.zip"
    fetch(f"https://github.com/luau-lang/luau/releases/download/{LUAU_REF}/luau-{target}.zip",
          archive, digest)
    binary = BUILD / ("luau.exe" if system == "Windows" else "luau")
    with zipfile.ZipFile(archive) as package:
        binary.write_bytes(package.read(binary.name))
    binary.chmod(0o755)
    run(binary, "tests/run.luau")


def audit():
    """Check the complete script inventory of the starter, including source."""
    seen = {}
    for item in ET.parse(PLACE).iter("Item"):
        kind = item.get("class")
        if kind not in {"Script", "LocalScript", "ModuleScript"}:
            continue
        source = item.findtext("./Properties/*[@name='Source']")
        if not source or not source.startswith("--!strict"):
            raise SystemExit("Missing or non-strict script in place")
        seen[source] = seen.get(source, 0) + 1
    expected = {}
    for path in sorted((ROOT / "src").rglob("*.luau")):
        source = path.read_text(encoding="utf-8")
        expected[source] = expected.get(source, 0) + 1
    if not expected or seen != expected:
        raise SystemExit("Place script inventory differs from src")
    print("Verified", sum(seen.values()), "scripts. Place SHA256", hashlib.sha256(PLACE.read_bytes()).hexdigest())


def multiplayer():
    project = json.loads(Path("default.project.json").read_text())
    tree = project["tree"]
    for node in (tree["ServerScriptService"]["FoundationServer"],
                 tree["ReplicatedStorage"]["Foundation"],
                 tree["StarterPlayer"]["StarterPlayerScripts"]["FoundationClient"]):
        node["$path"] = "../" + node["$path"]
    tree["ServerScriptService"]["RelayProbe"] = {"$path": "../tests/studio/RelayProbe.server.luau"}
    tree["StarterPlayer"]["StarterPlayerScripts"]["RelayProbe"] = {
        "$path": "../tests/studio/RelayProbe.client.luau"
    }
    project["name"] = "RelayTest"
    path = BUILD / "test.project.json"
    path.write_text(json.dumps(project, indent=2), encoding="utf-8")
    run("rojo", "build", path, "-o", BUILD / "RelayTest.rbxlx")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["validate", "test", "build", "audit", "serve", "format", "multiplayer-build"])
    command = parser.parse_args().command
    os.chdir(ROOT)
    BUILD.mkdir(exist_ok=True)
    if command == "multiplayer-build":
        return multiplayer()
    if command == "serve":
        return run("rojo", "serve")
    if command == "format":
        return run("stylua", "src", "tests")
    if command == "test":
        return test()
    if command == "validate":
        for folder in ("src", "tests"):
            for path in Path(folder).rglob("*.luau"):
                if not path.read_text(encoding="utf-8").startswith("--!strict\n"):
                    sys.exit(f"Missing strict header in {path}")
        run("stylua", "--check", "src", "tests")
        if not Path("roblox.yml").exists():
            run("selene", "generate-roblox-std")
        run("selene", "src", "tests")
        fetch(f"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/{TYPES_REF}/scripts/globalTypes.d.luau",
              TYPES, "e722cb7e0c4f50402f29c1d60d45fa9be107a5166627b0d3fa503c307df4069f")
        run("rojo", "sourcemap", "-o", "build/map.json")
        run("luau-lsp", "analyze", "--platform", "roblox", "--sourcemap", "build/map.json",
            "--definitions", TYPES, "src", "tests")
        test()
        multiplayer()
    if command != "audit":
        run("rojo", "build", "-o", PLACE)
    audit()


if __name__ == "__main__":
    main()
