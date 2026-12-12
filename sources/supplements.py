"""Check PMC attachments and reproduce descriptive summaries of Chen et al. Table S1."""
import argparse
import csv
from collections import defaultdict
import hashlib
from math import isfinite
from pathlib import Path
import re
from statistics import median
import subprocess
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent
CACHE = ROOT / "raw/library/supplements"
HOST = "https://pmc-oa-opendata.s3.amazonaws.com/"
REPORT = ROOT / "placement-summary.csv"


def inventory():
    with (ROOT / "attachments.csv").open() as f:
        return list(csv.DictReader(f))


def validate_manifest(rows):
    with (ROOT / "papers.csv").open() as f:
        sources = {p["doi"]: p["pmcid"] for p in csv.DictReader(f)}
    seen = set()
    for row in rows:
        key = row["object"]
        if (not re.fullmatch(r"PMC[0-9]+[.][0-9]+/[a-zA-Z0-9_-]+(?:[.]\d+)?[.](?:pdf|jpg|xlsx|docx)",key)
                or key.split(".")[0] != sources[row["doi"]] or key in seen
                or not re.fullmatch("[a-f0-9]{64}", row["sha256"])):
            raise ValueError(f"Invalid attachment record {key}")
        seen.add(key)
    if not seen:
        raise ValueError("Empty attachment list")


def download(key, dest):
    subprocess.run(["curl","-q","-fsSL","--proto","=https","--retry","2","--retry-all-errors",
                    "--connect-timeout","20","--max-time","600","--max-filesize","20000000",
                    HOST + key, "-o", str(dest)],check=True)


def check_files(rows, fetch):
    if fetch:
        CACHE.mkdir(exist_ok=True, parents=True)
    for row in rows:
        key = row["object"]
        path = CACHE / key
        if not path.exists() and fetch:
            path.parent.mkdir(exist_ok=True, parents=True)
            with TemporaryDirectory(dir=path.parent) as tmp:
                staged = Path(tmp) / "download"
                download(key, staged)
                if hashlib.sha256(staged.read_bytes()).hexdigest() != row["sha256"]:
                    raise ValueError(f"Unexpected attachment digest for {key}")
                staged.replace(path)
        if not path.exists():
            raise SystemExit(f"Missing {key}. Use the fetch command first.")
        if hashlib.sha256(path.read_bytes()).hexdigest() != row["sha256"]:
            raise ValueError(f"Changed attachment {key}. Check its provenance before replacing.")


def read_workbook(file):
    # Only the reviewed workbook is accepted by the caller. Read values without
    # loading external links, running macros or evaluating spreadsheet formulas.
    with ZipFile(file) as z:
        def xml(name):
            return ET.fromstring(z.read("xl/" + name + ".xml"))
        names = [s.get("name") for s in xml("workbook").findall(".//{*}sheet")]
        if names != ["TableS1","Table S2"]:
            raise ValueError("Unexpected worksheets")
        strings = ["".join(n.text or "" for n in s.findall(".//{*}t"))
                   for s in xml("sharedStrings")]
        sheets = []
        for n in (1,2):
            values = {}
            for c in xml(f"worksheets/sheet{n}").findall(".//{*}c"):
                value = c.findtext("{*}v")
                if value is not None:
                    values[c.get("r")] = strings[int(value)] if c.get("t") == "s" else value
            sheets.append(values)
    return sheets


def summarize(s1,s2):
    cols = ["Num_TreeTips","Num_Placement","Elapsed_Time_sec","Peak_RAM_Used_MiB","Replicate times"]
    if [s1[c+"2"] for c in "ABCDE"] != cols:
        raise ValueError("Unexpected TableS1 columns")
    if sum(k.startswith("A") for k in s2) != 5 or s2["A2"]!="Dataset":
        raise ValueError("Unexpected Table S2 dataset count")
    groups = defaultdict(dict)
    rows = sorted(int(k[1:]) for k in s1 if k.startswith("A") and int(k[1:])>2)
    if rows != list(range(3,163)):
        raise ValueError("Incomplete TableS1 rows")
    for i in rows:
        a,b,c,d,e = (s1[f"{col}{i}"] for col in "ABCDE")
        group = groups[int(a),int(b)]
        elapsed, ram = float(c),float(d)
        if int(e) in group or not all(isfinite(x) and x>0 for x in (elapsed,ram)):
            raise ValueError(f"Invalid measurement at row {i}")
        group[int(e)] = (elapsed,ram)
    if len(groups)!=16 or any(set(group)!=set(range(1,11)) for group in groups.values()):
        raise ValueError("Expected 16 designs with 10 replicates each")
    output = [["tree_tips","placement_rows","replicates","median_seconds","median_peak_MiB"]]
    for (tips,placements), group in sorted(groups.items()):
        elapsed,ram = zip(*group.values())
        output.append([tips,placements,len(group),f"{median(elapsed):.3f}",f"{median(ram):.3f}"])
    return "\n".join(",".join(map(str,r)) for r in output)+"\n"


if __name__=="__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("action",choices=["fetch","verify","summarize"])
    args = cli.parse_args()
    rows = inventory()
    validate_manifest(rows)
    check_files(rows, args.action=="fetch")
    workbook = next(r["object"] for r in rows if r["object"].endswith(".xlsx"))
    table = summarize(*read_workbook(CACHE / workbook))
    if args.action=="summarize":
        print(table,end="")
    else:
        if REPORT.read_text() != table:
            raise ValueError("Recomputed medians differ from the published summary")
        print(f"Verified {len(rows)} attachments and 16 sets of medians from 160 source measurements")
