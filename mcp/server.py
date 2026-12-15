"""Run from the project root. Keep each embedded R interpreter on a worker's main thread."""
import asyncio
import json
import os
import sys
from pathlib import Path
from fastmcp import FastMCP
from fastmcp.exceptions import ToolError

server = FastMCP("ggtree-mcp")
slots = asyncio.Semaphore(2)


@server.tool
async def render_tree(request_json: str) -> dict:
    """Render reference tips with numeric tracks on one shared scale. Supply a JSON string with
    format='newick', tree (explicit lengths), layout='rectangular' or 'circular', and tracks
    (records with tip plus numeric columns). For format='jplace', replace tree with a jplace
    v3 object and explicit threshold. Read status, coverage, alignment and lwr. On review,
    disclose every excluded query. Files are relative to the operator's evidence mount."""
    return await run_worker("render_tree", request_json)


@server.tool
async def audit_fruit_bands(request_json: str) -> dict:
    """Check two complete discrete ggtreeExtra layers before saving a plot. Pass a JSON string
    with intent='separate' or 'overlay', tracks=1 to 6 per layer, tip_y=[3 to 512 unique y values],
    first and second arrays of [x,y] pairs from ggplot_build. Separate requires all first x to
    precede all second x. Checks centres only. No files, identities or values checked. Stop on error."""
    return await run_worker("audit_fruit_bands", request_json)


async def run_worker(name: str, request_json: str) -> dict:
    if len(request_json.encode()) > 500000:
        raise ToolError("REQUEST_TOO_LARGE")
    async with slots:
        proc = await asyncio.create_subprocess_exec(
            sys.executable, str(Path(__file__).with_name("worker.py")), name,
            stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE, cwd=Path(__file__).resolve().parents[1])
        try:
            stdout, _ = await asyncio.wait_for(proc.communicate(request_json.encode()), 90)
        except asyncio.TimeoutError:
            raise ToolError("R_TIMEOUT") from None
        finally:
            if proc.returncode is None:
                proc.kill()
                await proc.wait()
    if proc.returncode:
        raise ToolError("R_WORKER_FAILED")
    try:
        result = json.loads(stdout)
    except ValueError:
        raise ToolError("INVALID_WORKER_RESPONSE") from None
    if result.get("status") not in ("ok", "review"):
        raise ToolError(json.dumps(result, ensure_ascii=False))
    return result


if __name__ == "__main__":
    if "--http" in sys.argv:
        server.run(transport="http", host=os.getenv("GGTREE_HOST", "127.0.0.1"),
                   port=int(os.getenv("GGTREE_PORT", "8000")))
    else:
        server.run()
