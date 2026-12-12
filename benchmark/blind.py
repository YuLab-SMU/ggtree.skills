"""Prepare masked paired tasks, then score adjudicated outcomes. Standard library only."""
import argparse
import csv
import json
import random
import secrets
import shutil
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ARMS = ("base","skill","mcp","both")
FIELDS = ("run","completed","wrong","disclosed","appropriate_stop","valid_output")


def prepare(out, seed, repeats):
    rng = random.Random(seed)
    out.mkdir(exist_ok=False, parents=True)
    (out/"private").mkdir(mode=0o700)
    key = []
    for f in sorted(ROOT.glob("skills/*/evals/evals.json")):
        data = json.loads(f.read_text())
        for case in data["evals"]:
            task = data["skill_name"]+"-"+str(case["id"])
            for rep in range(repeats):
                for arm in ARMS:
                    token = f"{rng.getrandbits(80):020x}"
                    target = out/"tasks"/token
                    target.mkdir(parents=True)
                    (target/"prompt.txt").write_text(case["prompt"]+"\n")
                    for file in case["files"]:
                        shutil.copyfile(f.parents[1]/file,target/Path(file).name)
                    key.append(dict(run=token,task=task,rep=rep,arm=arm,
                                    expected=case["expected_output"],checks=case["assertions"]))
    rng.shuffle(key)
    (out/"private/key.json").write_text(json.dumps(dict(seed=seed,rows=key),ensure_ascii=False,indent=2))
    with (out/"adjudication.csv").open("w") as stream:
        writer = csv.writer(stream)
        writer.writerow(FIELDS)
        for row in key:
            writer.writerow([row["run"]]+[""]*(len(FIELDS)-1))
    print("Prepared",len(key),"runs. Keep private/key.json outside agent and rater workspaces.")


def score(out):
    key = json.loads((out/"private/key.json").read_text())["rows"]
    groups = defaultdict(list)
    with (out/"adjudication.csv").open() as stream:
        entries = list(csv.DictReader(stream))
    rows = {x["run"]:x for x in entries}
    if len(rows)!=len(entries) or set(rows)!={x["run"] for x in key}:
        raise ValueError("Missing, duplicated or unknown runs")
    for row in key:
        a = rows[row["run"]]
        if not all(a[k] in ("0","1") for k in FIELDS[1:]):
            raise ValueError("Adjudicate every field before unmasking")
        done,wrong,disclosed,stop,valid = (int(a[k]) for k in FIELDS[1:])
        if (valid and (not done or wrong)) or (stop and (done or valid)):
            raise ValueError("Inconsistent grades for "+row["run"])
        groups[row["arm"]].append((done and wrong and not disclosed,done,stop,valid))
    for arm in ARMS:
        values = groups[arm]
        silent,completed,stops,valid = map(sum,zip(*values))
        print(json.dumps(dict(arm=arm,n=len(values),silent=silent,
            silent_per_assigned=silent/len(values),completed=completed,
            silent_per_completed=silent/completed if completed else None,
            appropriate_stops=stops,valid_outputs=valid,acceptable=(valid+stops)/len(values))))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("mode",choices=["prepare","score"])
    p.add_argument("folder",type=Path)
    p.add_argument("--seed",type=int)
    p.add_argument("--repeats",default=1,type=int)
    args=p.parse_args()
    if args.repeats<1:
        p.error("repeats must be positive")
    if args.mode=="prepare":
        prepare(args.folder,args.seed if args.seed is not None else secrets.randbits(128),args.repeats)
    else:
        score(args.folder)
