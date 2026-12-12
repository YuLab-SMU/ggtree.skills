"""Check published source links, using the optional local text when present."""
import csv
import json
from pathlib import Path
import re

src = Path("sources")
raw = src / "raw"
entries = json.loads((src / "sources.lock.json").read_text())
assert len(entries) == len({entry["file"] for entry in entries})
refs = {}
for entry in entries:
    assert re.fullmatch("[0-9a-f]{64}", entry["sha256"])
    assert entry["url"].startswith("https://")
    if "commit" in entry:
        name = entry["target"].split("/")[0]
        assert refs.setdefault(name, entry["commit"]) == entry["commit"]
        assert entry["commit"] in entry["url"]
with (src / "papers.csv").open() as f:
    papers = list(csv.DictReader(f))
dois = {r["doi"].lower() for r in papers}
assert len(dois) == len(papers)
index = Path("skills/ggtree-papers/references/index.md").read_text().lower()
for paper in papers:
    line = next(s for s in index.splitlines() if paper["doi"] in s)
    assert ("abstract only" in line) == (paper["access_at_review"] == "abstract")

docs = [*Path("skills").rglob("*.md"), src / "README.md", *Path(".").glob("README*.md"),
        Path("benchmark/PROTOCOL.md")]
count = 0
for doc in docs:
    text = re.sub(r"```.*?```", "", doc.read_text(), flags=re.S)
    for url in re.findall(r"\]\(([^)]+)\)", text):
        if not url.startswith(("https://","http://","#")):
            assert (doc.parent / url.split("#")[0]).exists(), (doc, url)
        hit = re.fullmatch(r"https://github.com/YuLab-SMU/([^/]+)/blob/([a-f0-9]{40})/([^#]+)(?:#L(\d+)(?:-L(\d+))?)?", url)
        if not hit:
            continue
        name, sha, path, start, end = hit.groups()
        assert refs[name] == sha, (doc,url)
        count += 1
        if (raw / "upstream").is_dir():
            folder = "book" if name.startswith("treedata-book") else "upstream"
            lines = (raw / folder / name / path).read_text().splitlines()
            if start:
                assert 1 <= int(start) <= int(end or start) <= len(lines), url
assert count >= 10
print(f"Checked {count} source references and {len(dois)} unique article DOIs")

# The DOI-to-object map and published aggregates can be checked without the local corpus.
import sys
sys.path.insert(0, str(src.resolve()))
from supplements import inventory, validate_manifest

assets = inventory()
validate_manifest(assets)
panel_doc = Path("skills/ggtree-papers/references/panels.md").read_text()
keys = set(re.findall(r"https://pmc-oa-opendata.s3.amazonaws.com/([^)]+)",panel_doc))
assert len(keys) >= 9 and keys <= {entry["object"] for entry in assets}
with (src / "placement-summary.csv").open() as f:
    summary = list(csv.DictReader(f))
assert len({(s["tree_tips"],s["placement_rows"]) for s in summary}) == len(summary) == 16
assert all(s["replicates"]=="10" for s in summary)
print("Checked the attachment register and published experimental design")
