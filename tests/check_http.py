"""Run against a disposable loopback-only deployment with a shared output mount."""
import asyncio
import json
import sys
from pathlib import Path
from fastmcp import Client
from test_transport import band_cases, check_band

async def check(url):
    async with Client(url) as client:
        tools = await client.list_tools()
        assert {tool.name for tool in tools} == {"render_tree","audit_fruit_bands"}
        a = json.loads(Path("examples/rectangular.json").read_text())
        b = json.loads(Path("examples/placements.json").read_text())
        for req, expected in [(a,"PASS"),(dict(a,tracks=a["tracks"][1:]),"TIP_COVERAGE"),
                              (b,"LWR_EXCLUSIONS")]:
            out = await client.call_tool("render_tree",{"request_json":json.dumps(req)},
                                         raise_on_error=False,timeout=90)
            assert out.is_error == (expected=="TIP_COVERAGE")
            assert expected in out.content[0].text, out
            if not out.is_error:
                bill = out.structured_content
                assert bill["alignment"]["status"]=="pass" and bill["code"]==expected
                assert len(bill["artifacts"]["files"])==3
            print("HTTP",expected)
        for req, expected in band_cases():
            out = await client.call_tool("audit_fruit_bands", {"request_json":json.dumps(req)},
                                         raise_on_error=False, timeout=90)
            check_band(out.content[0].text, out.is_error, expected)

if __name__=="__main__":
    asyncio.run(check(sys.argv[1]))
