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


def band_cases():
    split = json.loads(Path("examples/bands.json").read_text())
    collision = json.loads(Path("examples/bands-collision.json").read_text())
    fixtures = Path("skills/ggtree-extra-multiomics/evals/files")
    a, b, c, d = [json.loads((fixtures / f"coordinates-{k}.json").read_text()) for k in "abcd"]
    assert (a, b, c) == (split, collision, dict(collision, intent="overlay"))
    return [(a, "PASS"), (b, "BAND_COLLISION"), (c, "PASS"), (d, "BAND_TRACK_GRID"),
            (dict(split, intent="overlay"), "OVERLAY_MISMATCH")]


def check_band(text, error, code):
    assert bool(error) == (code != "PASS"), text
    bill = json.loads(text[text.index("{"):text.rindex("}") + 1])
    assert bill["code"] == code and bill["scope"] == "centres_only", bill
    assert bill["tips"] == 3 and bill["tracks"] == 2 and "artifacts" not in bill
    if code == "BAND_COLLISION":
        assert bill["first"] == bill["second"] == [3.18, 3.78]
    if code == "BAND_TRACK_GRID":
        assert bill["layer"] == "first" and bill["duplicate_y"] == [2]
        assert bill["example"] == {"y": 2, "centres": [3.18, 3.18]}
    print("bands", code, flush=True)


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
            assert {"render_tree","audit_fruit_bands"} <= {t["name"] for t in tools}, tools
            cases(lambda req: rpc("tools/call",dict(name="render_tree",
                  arguments=dict(request_json=json.dumps(req)))))
            for req, code in band_cases():
                res = rpc("tools/call", dict(name="audit_fruit_bands",
                            arguments=dict(request_json=json.dumps(req))))
                check_band(res["content"][0]["text"], res.get("isError"), code)
        finally:
            proc.terminate()


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        env = dict(os.environ,GGTREE_OUT=tmp)
        stdio(sys.argv[1:] or [sys.executable,"mcp/server.py"],env)
