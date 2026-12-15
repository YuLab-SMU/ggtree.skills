"""Build two skills-only local preview ZIPs. Do not include tests, data, or credentials."""
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root=Path(__file__).resolve().parents[1]
skills=list((root/"skills").glob("*/SKILL.md"))
for host in ("claude","codex"):
    info={"name":"ggtree-skills-preview","version":"0.1.0",
          "description":"Check ggtree papers, live R documentation, sample tracks, placements and spatial overlays."}
    if host=="codex":
        info["skills"]="./skills/"
    dest=root/"distribution"/(host+"-skills-preview.zip")
    with ZipFile(dest,"w",compression=ZIP_DEFLATED) as z:
        z.writestr("."+host+"-plugin/plugin.json",json.dumps(info,indent=2)+"\n")
        for f in sorted((root/"skills").rglob("*")):
            if f.is_file() and (f.name=="SKILL.md" or f.parent.name=="scripts" and f.suffix==".R" or
                                f.parent.name=="references" and f.suffix==".md" or
                                host=="codex" and f.name=="openai.yaml"):
                z.write(f,f.relative_to(root))
    with ZipFile(dest) as z:
        assert not z.testzip() and len([n for n in z.namelist() if n.endswith("/SKILL.md")])==len(skills)
        assert {"skills/ggtree-papers/references/index.md", "skills/ggtree-docs/references/routes.md",
                "skills/ggtree-docs/scripts/probe.R", "skills/ggtree-annotate/scripts/annotate.R",
                "skills/ggtree-extra-multiomics/scripts/bands.R",
                "skills/ggtree-papers/references/panels.md"} <= set(z.namelist())
        print(dest.name,len(z.namelist()),"files")
