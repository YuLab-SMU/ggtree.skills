"""Rebuild an optional, read-only reference collection. No upstream code runs."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import tarfile

BASE = Path(__file__).resolve().parent
RAW = BASE / "raw"
LOCK = json.loads((BASE / "sources.lock.json").read_text())
REPOS = {item["target"].split("/")[0]: item["commit"] for item in LOCK if "commit" in item}
TEXT = {".r", ".rd", ".rmd", ".qmd", ".md", ".bib", ".yml", ".rnw", ".rprofile", ".py"}
SPECIAL = {"DESCRIPTION", "CITATION", "NAMESPACE", "NEWS", "LICENSE"}


def safe(name):
    path = PurePosixPath(name)
    if not path.parts or path.is_absolute() or ".." in path.parts:
        raise ValueError(f"Invalid relative path {name!r}")
    return path


def download(url):
    if not url.startswith("https://"):
        raise ValueError("Only HTTPS sources are allowed")
    return subprocess.check_output([
        "curl", "-q", "-fsSL", "--proto", "=https", "--retry", "3", "--retry-all-errors",
        "--max-time", "120", "--connect-timeout", "15", "--max-filesize", "16000000", url
    ])


def materialize(item, verify):
    archive = RAW / "downloads" / safe(item["file"])
    if not archive.is_file() and not verify:
        try:
            data = download(item["url"])
        except subprocess.CalledProcessError:
            if "fallback" not in item:
                raise
            data = download(item["fallback"])
        if sha256(data).hexdigest() != item["sha256"]:
            raise ValueError(f"Download differs from lock for {archive.name}")
        archive.parent.mkdir(exist_ok=True, parents=True)
        archive.write_bytes(data)
    if sha256(archive.read_bytes()).hexdigest() != item["sha256"]:
        raise ValueError(f"Source differs from lock for {archive.name}")
    dest = RAW / item["kind"] / safe(item["target"])

    def write(path, content):
        if verify:
            if path.read_bytes() != content:
                raise ValueError(f"Extracted file changed at {path}")
        else:
            path.parent.mkdir(exist_ok=True, parents=True)
            path.write_bytes(content)
        return path

    if item["kind"] == "book":
        return [write(dest, archive.read_bytes())]
    paths = []
    with tarfile.open(archive) as tar:
        for entry in tar:
            if not entry.isfile():
                continue
            path = safe(entry.name)
            if path.suffix.lower() not in TEXT and path.name not in SPECIAL:
                continue
            relative = safe("/".join(path.parts[1:]))
            paths.append(write(dest / relative, tar.extractfile(entry).read()))
    if dest / "DESCRIPTION" not in paths:
        raise ValueError(f"Missing DESCRIPTION for {dest}")
    return paths


def inventory(paths):
    rows = ["snapshot,package,version,R_files,Rd_topics,vignettes,test_R_files,files"]
    for kind in ("release", "upstream", "book"):
        for name in sorted({p.relative_to(RAW / kind).parts[0] for p in paths if RAW / kind in p.parents}):
            root = RAW / kind / name
            group = [p.relative_to(root) for p in paths if root in p.parents]
            version = REPOS[name][:12] if kind == "book" else re.search(
                r"^Version:\s*(\S+)", (root / "DESCRIPTION").read_text(), re.M)[1]
            counts = [sum(p.parts[0] == d and p.suffix.lower() in ext for p in group)
                      for d, ext in [("R", {".r"}), ("man", {".rd"}),
                                     ("vignettes", {".rmd", ".qmd", ".rnw"}), ("tests", {".r"})]]
            rows.append(",".join(map(str, [kind, name, version, *counts, len(group)])))
    return "\n".join(rows) + "\n"


def live(repo, file):
    # Use the resolved SHA for both content and citation, even if HEAD moves.
    ref = json.loads(download(f"https://api.github.com/repos/YuLab-SMU/{repo}/commits/HEAD"))["sha"]
    if not re.fullmatch("[a-f0-9]{40}", ref):
        raise ValueError("Invalid GitHub commit")
    print(f"YuLab-SMU/{repo}    current {ref}    reference {REPOS[repo]}")
    if file:
        path = safe(file)
        if not re.fullmatch(r"[a-zA-Z0-9_.\-/]+", file) or (
                path.suffix.lower() not in TEXT and path.name not in SPECIAL):
            raise ValueError("Choose a text source path relative to the package or book")
        data = download(f"https://raw.githubusercontent.com/YuLab-SMU/{repo}/{ref}/{file}")
        print(f"https://github.com/YuLab-SMU/{repo}/blob/{ref}/{file}")
        for i, line in enumerate(data.decode().splitlines(), 1):
            print(f"{i:5} {line}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    commands = cli.add_subparsers(dest="mode", required=True)
    commands.add_parser("sync", help="Restore pinned code, documentation and book sources")
    commands.add_parser("verify", help="Check archives, extracted files and inventory offline")
    head = commands.add_parser("live", help="Read current public upstream text without changing the reference")
    head.add_argument("repo", choices=sorted(REPOS))
    head.add_argument("file", nargs="?")
    args = cli.parse_args()
    if args.mode == "live":
        live(args.repo, args.file)
    else:
        with ThreadPoolExecutor(max_workers=4) as pool:
            paths = [p for batch in pool.map(lambda i: materialize(i, args.mode == "verify"), LOCK) for p in batch]
        table = inventory(paths)
        report = BASE / "inventory.csv"
        if args.mode == "verify":
            if report.read_text() != table:
                raise ValueError("Inventory changed")
        else:
            report.write_text(table)
        print(f"{len(LOCK)} inputs, {len(paths)} extracted files")
