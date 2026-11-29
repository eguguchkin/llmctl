# The framework's single smoke validator (fix:w42-smoke-core; moved from the
# adapters — their copies were byte-identical). Checks a /v1/chat/completions
# response for content and the model echo. Modes (argv): [model] [stream|tools]
#   text   — default: JSON, message.content non-empty, d.model == model
#   tools  — content non-empty OR tool_calls non-empty (the engine accepted
#            the tool-shaped request and answered with valid choices)
#   stream — an SSE stream: data chunks with delta.content present, the
#            terminal [DONE], the assembled content non-empty, the model
#            echo on a chunk
# rc 0 = the check passed; rc 1 = failed (empty / wrong echo / broken stream)
import json, sys

model = sys.argv[1] if len(sys.argv) > 1 else ""
mode = sys.argv[2] if len(sys.argv) > 2 else "text"

if mode == "stream":
    chunks = 0
    done = False
    saw_model = False
    parts = []
    for line in sys.stdin:
        line = line.strip()
        if not line.startswith("data:"):
            continue
        payload = line[5:].strip()
        if payload == "[DONE]":
            done = True
            break
        try:
            d = json.loads(payload)
        except ValueError:
            continue
        if d.get("model") == model:
            saw_model = True
        ch = (d.get("choices") or [{}])[0].get("delta") or {}
        part = ch.get("content")
        if part:
            parts.append(part)
            chunks += 1
    body = "".join(parts)
    print("answer(sse):", (body or "")[:60].strip() or "(EMPTY)",
          "[%d chunks, DONE=%s, model=%s]" % (chunks, done, saw_model))
    sys.exit(0 if (body.strip() and done and saw_model) else 1)

d = json.load(sys.stdin)
if d.get("model") != model:
    print("answer: MODEL-ECHO %r != %r" % (d.get("model"), model))
    sys.exit(1)
msg = (d.get("choices") or [{}])[0].get("message") or {}
if mode == "tools":
    calls = [tc.get("function", {}).get("name")
             for tc in (msg.get("tool_calls") or [])]
    body = (msg.get("content") or "").strip()
    print("answer(tools):", body[:60] or ("tool_calls=" + str(calls)))
    sys.exit(0 if (body or calls) else 1)
c = (msg.get("content") or "").strip()
print("answer:", c[:60] or "(EMPTY)")
sys.exit(0 if c else 1)
