"""Self-check for the post() reasoning fallback (the thinking-model turn
that ends inside the thought). Run: python3 core/py/bench/test_bench_run.py"""
import json
import sys
import unittest.mock as mock
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bench_run


def fake_response(body):
    resp = mock.Mock(returncode=0)
    resp.stdout = json.dumps(body).encode()
    return resp


def call(body):
    with mock.patch.object(bench_run.subprocess, "run", return_value=fake_response(body)):
        return bench_run.post(1, "m", [{"role": "user", "content": "x"}], 16, 60)


def resp(content, reasoning=None, ctok=9):
    msg = {"content": content}
    if reasoning is not None:
        msg["reasoning_content"] = reasoning
    return {"choices": [{"message": msg}],
            "usage": {"completion_tokens": ctok, "prompt_tokens": 5},
            "timings": {"prompt_ms": 123}}


ok, wall, ptok, ctok, timings, content, err, src = call(resp("the answer"))
assert ok and content == "the answer" and err is None and src is None, "plain content path broken"
assert ctok == 9 and timings == {"prompt_ms": 123}, "usage/timings lost on the plain path"

ok, wall, ptok, ctok, timings, content, err, src = call(resp("", reasoning="a thought"))
assert ok and content == "a thought" and err is None, "reasoning fallback broken"
assert src == "reasoning" and ctok == 9 and timings is not None, "fallback row lost the marker/usage/timings"

ok, wall, ptok, ctok, timings, content, err, src = call(resp("", reasoning="  "))
assert not ok and err == "empty content in the answer" and src is None, "both-empty must stay an error"

ok, wall, ptok, ctok, timings, content, err, src = call(resp(None))
assert not ok and err == "empty content in the answer", "null content must stay an error"

# measure_line journals the marker on the fallback rows only
import tempfile
with tempfile.NamedTemporaryFile("r", suffix=".jsonl", delete=False) as fh:
    jpath = fh.name
jl = bench_run.Journal(jpath)
with mock.patch.object(bench_run.subprocess, "run", return_value=fake_response(resp("", reasoning="t"))):
    ok, content = bench_run.measure_line(1, "m", [], 16, 60, jl, scenario="session", turn=1, bench_pass=1)
assert ok and content == "t", "measure_line lost the fallback answer"
row = json.loads(open(jpath).read().strip())
assert row.get("answer_source") == "reasoning" and row["error"] is None, "fallback marker not journaled"
with mock.patch.object(bench_run.subprocess, "run", return_value=fake_response(resp("ok"))):
    bench_run.measure_line(1, "m", [], 16, 60, jl, scenario="solo", run=1)
rows = open(jpath).read().strip().splitlines()
assert len(rows) == 2 and "answer_source" not in json.loads(rows[1]), "marker leaked onto a plain row"

print("test_bench_run: 6 checks passed")
