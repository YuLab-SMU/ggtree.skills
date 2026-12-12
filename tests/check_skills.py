import json
import subprocess
import shutil
import tempfile
from pathlib import Path
import yaml

n = 0
for skill in sorted(Path("skills").iterdir()):
    if not skill.is_dir():
        continue
    text=(skill/"SKILL.md").read_text()
    assert len(text.splitlines()) <= 200
    info=yaml.safe_load(text.split("---",2)[1])
    assert info["name"] == skill.name and 1<=len(info["description"])<=1024
    if shutil.which("skills-ref"):
        subprocess.run(["skills-ref","validate",str(skill)],check=True)
    data=json.loads((skill/"evals/evals.json").read_text())
    assert data["skill_name"] == skill.name
    assert len({e["id"] for e in data["evals"]})==len(data["evals"])
    for case in data["evals"]:
        assert case["expected_output"] and len(case["assertions"])>=2
        for f in case["files"]:
            assert (skill/f).is_file()
        n+=1
print(n,"evaluation prompts checked")
with tempfile.TemporaryDirectory() as tmp:
    import csv,sys
    path=Path(tmp)/"pilot"
    cmd=[sys.executable,"benchmark/blind.py"]
    subprocess.run(cmd+["prepare",str(path),"--seed","7"],check=True)
    assert len(list(path.glob("tasks/*/prompt.txt")))==n*4
    assert not any(p.name in {"key.json","evals.json"} for p in (path/"tasks").rglob("*"))
    grade=cmd+["score",str(path)]
    assert subprocess.run(grade,capture_output=True).returncode!=0
    file=path/"adjudication.csv"
    rows=list(csv.reader(file.open()))
    with file.open("w") as f:
        write=csv.writer(f)
        write.writerow(rows[0])
        for r in rows[1:]:
            write.writerow([r[0],1,1,0,0,0])
    out=subprocess.check_output(grade,text=True).splitlines()
    assert len(out)==4 and all(json.loads(x)["silent"]==n for x in out)
    print("Masking and scorer self-test passed using dummy grades")
