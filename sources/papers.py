"""Rebuild or inspect the local get-paper collection. Raw content stays local."""
from pathlib import Path
import argparse
import csv
import sqlite3
import subprocess

BASE = Path(__file__).resolve().parent
LIB = BASE / "raw" / "library"
with (BASE / "papers.csv").open() as f:
    RECORDS = list(csv.DictReader(f))


def fetch():
    LIB.parent.mkdir(parents=True, exist_ok=True)
    if not (LIB / "literature.yml").exists():
        subprocess.run(["get-paper", "init", str(LIB), "--project", "ggtree", "--question",
                        "Which ggtree methods support tree annotations and placement audits?",
                        "--query", "ggtree", "--since", "2012"], check=True)
    queue = LIB / "dois.txt"
    queue.write_text("".join(r["doi"] + "\n" for r in RECORDS))
    for step in (["add","--file",str(queue),"--requeue"],
                 ["enrich","--fill-ids","--requeue"],
                 ["fetch","--tier","all","--pdfs-dir",str(LIB / "pdfs")],
                 ["audit"]):
        subprocess.run(["get-paper", *step, "--project-dir", str(LIB)], check=True)


def inspect():
    db = LIB / "data" / "papers.sqlite"
    if not db.exists():
        raise SystemExit("No local library. Run python3 sources/papers.py fetch first.")
    with sqlite3.connect(db.as_uri()+"?mode=ro", uri=True) as con:
        for r in RECORDS:
            hit = con.execute("""
              SELECT p.abstract, f.local_path FROM papers p
              JOIN paper_identifiers i ON p.id=i.paper_id
              LEFT JOIN paper_fulltexts f ON f.paper_id=p.id
              WHERE i.id_type='doi' AND lower(i.id_value)=?
            """, (r["doi"],)).fetchone()
            if not hit:
                raise SystemExit("Missing DOI " + r["doi"])
            abstract, path = hit
            if path and (LIB / path).is_file():
                location = (LIB / path).relative_to(BASE.parent)
            else:
                location = "abstract only" if abstract else "metadata only"
            print(f'{r["key"]:18} {location}')


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("action", choices=["fetch", "status"])
    if cli.parse_args().action == "fetch":
        fetch()
    inspect()
