"""Exercise MCP over real stdio pipes or a running HTTP server. No model needed."""
import json
import os
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory


def cases(call):
    base = json.loads(Path("examples/rectangular.json").read_text())
    for req, code in [(base, "PASS"),
                      (dict(base, tracks=base["tracks"][:-1]), "TIP_COVERAGE"),
                      (json.loads(Path("examples/placements.json").read_text()), "LWR_EXCLUSIONS")]:
        result = call(req)
        error = code == "TIP_COVERAGE"
        assert bool(result.get("isError")) == error, result
        msg = result["content"][0]["text"]
        bill = json.loads(msg[msg.index("{"):msg.rindex("}")+1])
        assert bill["code"] == code, bill
        if error:
            assert bill["coverage"]["missing"] == ["D"] and bill["artifacts"] is None
        else:
            assert bill["alignment"]["checked_cells"] == 2*len(req["tracks"])
            assert len(bill["artifacts"]["files"]) == 3
        if code == "LWR_EXCLUSIONS":
            assert bill["lwr"]["excluded"] == 2
        print(code, flush=True)


def stdio(cmd, env):
    with subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          text=True, env=env) as proc:
        try:
            counter = 0
            def rpc(method, params, notice=False):
                nonlocal counter
                counter += 1
                obj = dict(jsonrpc="2.0", method=method, params=params)
                if not notice:
                    obj["id"] = counter
                print(json.dumps(obj), file=proc.stdin, flush=True)
                if not notice:
                    line = proc.stdout.readline()
                    assert line, "MCP server ended before response"
                    packet = json.loads(line)
                    assert packet.get("id")==counter and "result" in packet, packet
                    return packet["result"]
            rpc("initialize",dict(protocolVersion="2025-06-18",capabilities={},
                                  clientInfo=dict(name="pilot",version="0.1")))
            rpc("notifications/initialized",{},True)
            tools = rpc("tools/list",{})["tools"]
            assert "render_tree" in [t["name"] for t in tools], tools
            cases(lambda req: rpc("tools/call",dict(name="render_tree",
                  arguments=dict(request_json=json.dumps(req)))))
        finally:
            proc.terminate()


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        env = dict(os.environ,GGTREE_OUT=tmp)
        stdio(sys.argv[1:] or [sys.executable,"mcp/server.py"],env)
