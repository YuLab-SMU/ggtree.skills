"""Use an isolated, explicitly enrolled R session. Prove routing by checking its own output root."""
import json
import os
import subprocess
import tempfile
import time
from pathlib import Path
from test_transport import stdio

with tempfile.TemporaryDirectory(dir="/tmp") as base:
    tmp = Path(base)
    env = dict(os.environ, MCPTOOLS_SOCKET_DIR=base)
    loop = """mcptools::mcp_session()
    file.create(file.path(Sys.getenv("MCPTOOLS_SOCKET_DIR"),"ready"))
    repeat {later::run_now(0.05); Sys.sleep(0.01)}"""
    with subprocess.Popen(["Rscript","--vanilla","-e",loop],
                          env=dict(env,GGTREE_OUT=str(tmp/"active"))) as active:
        try:
            for _ in range(100):
                if (tmp/"ready").exists():
                    break
                time.sleep(.05)
            assert (tmp/"ready").exists()
            stdio(["Rscript","--vanilla","mcp/local.R","--active"],
                  dict(env,GGTREE_OUT=str(tmp/"fallback")))
            assert not (tmp/"fallback").exists(), "Unexpected fallback"
            reports = [json.loads(x.read_text()) for x in (tmp/"active").glob("*/audit.json")]
            assert sorted(r["status"] for r in reports)==["ok","review"]
            print("Enrolled R session produced both bundles")
        finally:
            active.terminate()
