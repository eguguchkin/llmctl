#!/usr/bin/env python3
# Purpose: the HTTP/math of the halogen `lctl agent-check` (F3c; SPEC §7)
#   — deterministic POST /v1/chat/completions with the FX/CX window
#   envelope (temperature 0 = greedy, reasoning_effort "none", max_tokens
#   per scenario; NOT /no_think and NOT chat_template_kwargs). The timings
#   are read FROM THE RESPONSE BODY — halogen has timings in EVERY
#   response (the llama-server form: prompt_n/predicted_n/prompt_ms/
#   predicted_ms/cache_n/draft_n/draft_n_accepted, docs/api.md); a missing
#   timings → a structural FAIL (rc 1, the stderr reason) — this is how a
#   halogen revision change degrades, not silently. The orchestration/
#   references/rc — bash (agentcheck.sh, commands.sh); here only the
#   transport, the prompt generation (this file's literals; the bench
#   fixture has nothing to do with agent-check) and printing the
 #   `CHECK <name> key=val…` lines that bash parses. The difference from the
#   gufo harness: there is no component_cache reuse field in the body —
#   the cache hit is counted by cache_n (after a recreate the RAM is empty
#   → cache_n>0 proves a disk restore; documented in agentcheck.sh); the
#   cacheverify* modes are not carried over (`lctl cache` does not exist).
#
# Modes (argv[1]):
#   stage1 — the agent-check before the restart: a session of 15 turns (a
#            doc of ~6.6k from 16 facts ×11, the history grows) + the
#            follow-up ladder 5k/25k/100k (turn1+turn2 = 6 requests) +
#            [doc 25k][q1→q2] + the turn1 of the restore conversation (the
#            state → $LCTL_AGENT_STATE); 24 requests; prints CHECK
#            session/followup/docq.
#   stage2 — the agent-check after the restart: a run of the same restore
#            conversation (the first request after a recreate — ONE retry,
#            F15); prints CHECK restore turn2=… cache_n=….
#
# Side effects: http requests (the transport — curl from PATH, -m 1200 as
#   in the windows; the battery's faux-bin seam); writing
#   $LCTL_AGENT_STATE (a JSON of messages+answers) in stage1 — bash
#   provides the path.
#
# Limitations/assumptions: stdlib only; the port — argv[2] (the env
#   fallback LCTL_AGENT_PORT, default 11435 — the Round 6 single port),
#   the model — argv[3] (ROUTE_MODEL); the retry is EXACTLY ONE and only
#   for the run's first request (the core warm-up, F15; the
#   LCTL_SMOKE_RETRY_S pause, default 15); the prompts have no IPs/hosts.
#
# @param 1: stage1|stage2
# @param 2: /^[0-9]+$/     # the server port
# @param 3: string         # the model name (ROUTE_MODEL)
# @stdout string           # progress lines + CHECK lines
# @returns integer         # 0 — all requests worked; 1 — a structural
#   failure (transport/JSON/timings/state), 2 — bad arguments
import json
import os
import subprocess
import sys
import time

TIMEOUT_S = 1200          # the FX/CX windows: the request budget with a long prefill
TAG = "lctl-agentcheck"   # a fixed conversation marker (determinism)
UNIT = ("Describe in detail the structure of a linked list, a stack and a queue in Python, "
        "with examples of operations and the complexity of each operation. ")

# The session's working note (the HX-A window's agent_bench protocol:
# 16 facts ×11 ≈ 35k chars ≈ 6.6k tokens) — facts about the halogen/llmctl
# domain, no hosts/IPs; the sources — the halogen-flash-server 0.20.7 docs
# (FLAGS/api/codex) and the in-repo window-fact measurements.
FACTS = [
    "halogen-flash-server is an inference engine for the flash-next checkpoint; on the machine it lives in rootless podman, port 11435.",
    "every answer carries timings in the llama-server form: prompt_n, predicted_n, prompt_ms, predicted_ms, cache_n, draft_n, draft_n_accepted.",
    "cache_n in timings — how many prompt tokens were answered from cache; a full prefill gives cache_n=0.",
    "the prompt-cache is two-tier: entries in RAM plus the HALOGEN_CACHE_DIR disk tier; a conversation missing from memory is restored from the disk on the next turn, byte-for-byte.",
    "after a restart the RAM cache is empty: any cache_n greater than zero on the first turn of the same conversation — a restore from the disk tier.",
    "the KV pool: HALOGEN_KV_POOL_POSITIONS positions for all conversations at once; the default 2×HALOGEN_CTX capped at 1048576; admission reserves the prompt plus max_tokens.",
    "KV_SLOTS — how many conversations live in the pool (a latency policy); prod — 4 slots over one pool of 524288 positions.",
    "HALOGEN_KV8=1 stores the KV in int8: the same memory holds twice the positions; /health shows the format as kv_cache=bf16|int8.",
    "the halogen speculation: an MTP drafter depth-2 (up to 7, the cost rule) plus an ngram prompt lookup; draft_n counts the proposals of both mechanisms.",
    "temperature 0 gives byte-for-byte the same output as serial greedy decoding — a single request or a batch, with a cache or without.",
    "reasoning_effort none disables reasoning; the value off is rejected by the server with a 400.",
    "halogen has /health, /v1/models, /slots and a Prometheus /metrics with the llama-server names plus its own halogen:* counters.",
    "the model canon is set by the HALOGEN_MODEL_ID env; there is no load_completed line in the log — the model name comes from the constant, the route — from /health.",
    "the per-request log line serve_api: mtp N tok = T t/s | rounds, commit/round | prefill — the source of the live watch rates.",
    "HALOGEN_HOST_RESERVE_GIB (default 20) — how much RAM the server leaves free given the KV pool size; the ngram table is read through the file cache.",
    "the watchdog raises the server once a minute when the stop marker is absent; the smoke after a recreate makes one retry on the core warm-up.",
]
QUESTIONS = [
    "How is the halogen prompt-cache built and what tiers does it consist of?",
    "What fields does timings have and what does cache_n mean?",
    "How to tell from an answer that a conversation was restored from disk after a restart?",
    "How is the KV pool built and what does admission reserve?",
    "How many slots are there in prod and over which pool?",
    "What does HALOGEN_KV8=1 do and how is it visible in /health?",
    "What does the halogen speculation consist of and what does draft_n count?",
    "Which request envelope gives greedy decoding without reasoning?",
    "What observability endpoints does halogen have?",
    "Where is the model canon set and why is the name not read from the log?",
    "What is the source of the live watch rates?",
    "What does HALOGEN_HOST_RESERVE_GIB affect?",
    "How does the halogen stack come up on the machine?",
    "Why does the smoke retry after a recreate?",
    "How are the follow-up requests built in the cache: what is reused?",
]
SYS_SHORT = "You are an engineer-expert. Answer briefly."
RESTORE_Q1 = "Give a five-point plan."
RESTORE_Q2 = "Shrink the plan to one point."


class StructFail(Exception):
    """A structural failure: transport/JSON/timings/state — rc 1 at the caller."""


def retry_pause():
    # @returns float  # the retry pause (env LCTL_SMOKE_RETRY_S; default 15, F15)
    try:
        return float(os.environ.get("LCTL_SMOKE_RETRY_S") or 15)
    except ValueError:
        return 15.0


def post(url, model, messages, max_tokens, allow_retry):
    # @param 4: integer  # the scenario's max_tokens (session 128,
    #   follow-up/docq 64–96)
    # @param 5: bool     # True — the run's first request gets ONE retry (F15)
    # @returns (float, str, dict)  # (wall s, content, timings from the body)
    body = json.dumps({"model": model, "messages": messages,
                       "max_tokens": max_tokens, "temperature": 0,
                       "reasoning_effort": "none"}).encode()
    pause = retry_pause()
    for attempt in (1, 2):
        t0 = time.time()
        p = subprocess.run(
            ["curl", "-fsS", "-m", str(TIMEOUT_S),
             "-H", "Content-Type: application/json",
             "--data-binary", "@-", url],
            input=body, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        wall = time.time() - t0
        if p.returncode == 0 and p.stdout.strip():
            try:
                d = json.loads(p.stdout.decode("utf-8", "replace"))
            except ValueError:
                raise StructFail("the answer is not JSON (a broken body) — see lctl logs")
            t = d.get("timings")
            if not isinstance(t, dict):
                raise StructFail("timings missing from the answer — check the halogen revision "
                                 "(timings in every answer, docs/api.md)")
            try:
                ans = d["choices"][0]["message"]["content"]
            except (KeyError, IndexError, TypeError):
                raise StructFail("no choices[0].message.content in the answer")
            if not (ans or "").strip():
                raise StructFail("empty content in the answer (a warm-up? the retry did not help)")
            return wall, ans, t
        if attempt == 1 and allow_retry:
            print("the first request did not answer (curl rc=%s) — retrying in %.0fs (F15)"
                  % (p.returncode, pause), flush=True)
            if pause > 0:
                time.sleep(pause)
            continue
        raise StructFail("the request did not answer (curl rc=%s) — is the server alive? see lctl logs"
                         % p.returncode)
    raise StructFail("unreachable")  # the loop always exits via return/raise


def cache_n_of(timings):
    # @returns integer  # cache_n from the timings (the cache hit in
    #   prompt tokens); missing → 0. halogen does not return a reuse
    #   (live|disk) field in the body: after a recreate the RAM is empty,
    #   so cache_n>0 in stage2 proves a disk restore (bash).
    try:
        return int(timings.get("cache_n") or 0)
    except (TypeError, ValueError):
        return 0


def doc_k(approx_k):
    # @returns string  # a deterministic document of ~25k tokens × 40-char repetitions
    return UNIT * int(approx_k * 40)


def save_state(path, messages):
    # @raises StructFail  # a write failure → a structural failure (the caller dies)
    try:
        with open(path, "w", encoding="utf-8") as fh:
            json.dump({"messages": messages}, fh, ensure_ascii=False)
    except OSError as e:
        raise StructFail("the state was not written to %s: %s" % (path, e))


def load_state(path):
    # @returns list     # the conversation's messages from stage1
    try:
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)["messages"]
    except (OSError, ValueError, KeyError, TypeError) as e:
        raise StructFail("the state is not readable from %s: %s (the first chunk never ran?)"
                         % (path, e))


def stage_session(url, model):
    # A session of 15 turns: a doc of ~6.6k + system + Q→A, the history
    # grows (the agent_bench protocol); the total wall = the sum of the
    # turns' walls (the ref_flash_session reference in agentcheck.sh; the
    # value's source — a live run, the EXP-007 pattern).
    doc = "\n".join("Fact %d: %s" % (i + 1, f) for i, f in enumerate(FACTS)) * 11
    msgs = [{"role": "system", "content":
             "You are an engineer-expert on inference engines. Answer from the memo, briefly, without reasoning."},
            {"role": "user", "content":
             "Here is the working memo:\n%s\n\nAnswer the questions only from it." % doc}]
    total = 0.0
    for i, q in enumerate(QUESTIONS):
        full = msgs + [{"role": "user", "content": q}]
        w, ans, t = post(url, model, full, 128, allow_retry=(i == 0))
        total += w
        print("turn %d: wall=%.2fs prompt_ms=%s" % (i + 1, w, t.get("prompt_ms") or "?"), flush=True)
        msgs = full + [{"role": "assistant", "content": ans}]
    print("CHECK session total=%.2f" % total, flush=True)


def stage_ladder(url, model):
    # The follow-up ladder 5k/25k/100k: turn1 (doc+question) → turn2
    # (follow-up); the verdict is only for 25k (bash), all walls and
    # cache_n printed.
    walls = {}
    for k in (5, 25, 100):
        base = [{"role": "system", "content": SYS_SHORT},
                {"role": "user", "content":
                 "%s\n[marker %s-%dk]\nList the key data structures." % (doc_k(k), TAG, k)}]
        w1, ans, _ = post(url, model, base, 128, allow_retry=False)
        w2, _, t2 = post(url, model,
                         base + [{"role": "assistant", "content": ans},
                                 {"role": "user", "content":
                                  "Now the main limitation, in one sentence."}],
                         64, allow_retry=False)
        walls[k] = w2
        print("ladder %dk: turn1=%.2fs follow-up=%.2fs (cache_n=%s)"
              % (k, w1, w2, cache_n_of(t2)), flush=True)
    print("CHECK followup k5=%.2f k25=%.2f k100=%.2f"
          % (walls[5], walls[25], walls[100]), flush=True)


def stage_docq(url, model):
    # [doc 25k][q1] → [doc 25k][q2]: the same document in TWO independent
    # requests — q2 is fast on the live cache (the cache effect; cache_n
    # is the signal).
    doc = doc_k(25)
    m1 = [{"role": "user", "content": "%s\n[marker %s-docq]\nQuestion 1: name three data structures." % (doc, TAG)}]
    w1, _, _ = post(url, model, m1, 96, allow_retry=False)
    m2 = [{"role": "user", "content": "%s\n[marker %s-docq]\nQuestion 2: what is the complexity of a stack?" % (doc, TAG)}]
    w2, _, t2 = post(url, model, m2, 64, allow_retry=False)
    print("docq: q1=%.2fs q2=%.2fs (cache_n=%s)" % (w1, w2, cache_n_of(t2)), flush=True)
    print("CHECK docq q2=%.2f" % w2, flush=True)


def stage1(url, model, state_path):
    if not state_path:
        raise StructFail("LCTL_AGENT_STATE is not set — bash must provide the state file path")
    stage_session(url, model)
    stage_ladder(url, model)
    stage_docq(url, model)
    # (d)-turn1: a 25k conversation for the restart-restore; the state →
    # the state file
    msgs = [{"role": "system", "content": SYS_SHORT},
            {"role": "user", "content": "%s\n[marker %s-restore]\n%s" % (doc_k(25), TAG, RESTORE_Q1)}]
    w, ans, _ = post(url, model, msgs, 64, allow_retry=False)
    save_state(state_path, msgs + [{"role": "assistant", "content": ans}])
    print("restore: the 25k conversation saved (turn1=%.2fs) → %s" % (w, state_path), flush=True)


def stage2(url, model, state_path):
    # After the restart: a run of the same conversation. cache_n>0 — the
    # disk tier works (the RAM empty after a recreate); cache_n=0 — a FAIL
    # at the caller.
    full = load_state(state_path) + [{"role": "user", "content": RESTORE_Q2}]
    w, _, t = post(url, model, full, 64, allow_retry=True)  # the first after a recreate
    print("CHECK restore turn2=%.2f cache_n=%d" % (w, cache_n_of(t)), flush=True)


def main(argv):
    mode = argv[0] if argv else ""
    if mode not in ("stage1", "stage2"):
        print("usage: agent_check.py <stage1|stage2> [port] [model]",
              file=sys.stderr)
        return 2
    port = argv[1] if len(argv) > 1 and argv[1] else os.environ.get("LCTL_AGENT_PORT", "11435")  # Round 6: the single port
    model = argv[2] if len(argv) > 2 else ""
    state_path = os.environ.get("LCTL_AGENT_STATE") or ""
    if not model:
        print("agent_check: no model passed (argv[3]) — is ROUTE_MODEL empty?", file=sys.stderr)
        return 2
    url = "http://127.0.0.1:%s/v1/chat/completions" % port
    try:
        if mode == "stage1":
            stage1(url, model, state_path)
        else:
            stage2(url, model, state_path)
    except StructFail as e:
        print("agent_check: %s" % e, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
