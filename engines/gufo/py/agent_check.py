#!/usr/bin/env python3
# Purpose: the HTTP/math of `lctl agent-check` (SPEC §7) and of the
#   control follow-up the control cache-verify — deterministic POST
#   /v1/chat/completions with the FX/CX window envelope (temperature 0 =
#   greedy, reasoning_effort "none", max_tokens per scenario; NOT /no_think
#   and NOT chat_template_kwargs). The timings are read FROM THE RESPONSE
#   BODY (timings.prompt_ms, component_cache.reuse = none|live|disk) — no
#   log parsing for the numbers; a missing timings → a structural FAIL
#   (rc 1, the stderr reason) — this is how a gufo revision change
#   degrades, not silently. The orchestration/references/rc — bash
#   (lib/agentcheck.sh, commands.sh); here only the transport, the prompt
#   generation (this file's literals; F12: the bench fixture has nothing
 #   to do with agent-check) and printing the `CHECK <name> key=val…` lines
#   that bash parses.
#
# Modes (argv[1]):
#   stage1       — the agent-check before the restart: a session of 15
#                  turns (a doc of ~6.6k from 16 facts ×11, the history
#                  grows) + the follow-up ladder 5k/25k/100k
#                  (turn1+turn2 = 6 requests) + [doc 25k][q1→q2] + the
#                  turn1 of the restore conversation (the state →
#                  $LCTL_AGENT_STATE); 24 requests; prints CHECK
#                  session/followup/docq.
#   stage2       — the agent-check after the restart: a run of the same
#                  restore conversation (the first request after a
#                  recreate — ONE retry, F15); prints CHECK restore
#                  turn2=… reuse=….
#   cacheverify1 — the cache --verify before the restart: doc 5k → q1 →
#                  follow-up (2 requests), the state → $LCTL_AGENT_STATE;
#                  prints CHECK cacheverify turn2=… reuse=….
#   cacheverify2 — the cache --verify after the restart: a run of the same
#                  conversation (1 request, one retry); prints CHECK
#                  restore ….
#
# Side effects: http requests (the transport — curl from PATH, -m 1200 as
#   in the windows; the battery's faux-bin seam); writing
#   $LCTL_AGENT_STATE (a JSON of messages+answers) in
#   stage1/cacheverify1 — bash provides the path.
#
# Limitations/assumptions: stdlib only; the port — argv[2] (the env
#   fallback LCTL_AGENT_PORT), the model — argv[3] (a ROUTE_MODEL with
#   spaces goes as one argv value, into the JSON via json.dumps); the
#   retry is EXACTLY ONE and only for the run's first request (the core
#   warm-up, F15; the LCTL_SMOKE_RETRY_S pause, default 15); the prompts
#   have no IPs/hosts.
#
# @param 1: stage1|stage2|cacheverify1|cacheverify2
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
TAG = "lctl-agentcheck"  # a fixed conversation marker (determinism)
UNIT = ("Describe in detail the structure of a linked list, a stack and a queue in Python, "
        "with examples of operations and the complexity of each operation. ")

# The session's working note (the HX-A window's agent_bench protocol:
# 16 facts ×11 ≈ 35k chars ≈ 6.6k tokens) — facts about the gufo
# domain, no hosts/IPs.
FACTS = [
    "gufo is an inference engine in the gufo-runtime image; the server lives in rootless podman with the /dev/kfd and /dev/dri devices.",
    "the gufo draft speculation: dflash2 for 27B and MTP for flash-next; draft_limit is visible in load_completed.",
    "the gufo cache is two-tier: a ram-cache with capacity_bytes and a disk tier with disk_capacity_bytes; ram_cache=on/off in the configured line.",
    "the component-cache survives a server restart through the disk tier: the next turn of the same conversation is restored in a fraction of a second.",
    "the reuse in timings.component_cache takes none, live and disk: none — a full prefill, live — from RAM, disk — from the disk tier.",
    "the context in a multi-profile is picked by a descending probe ladder; the first step that loads becomes the pair canon.",
    "two 262144 sessions on 27B are refused by admission: \"leave 0 MiB for the RAM cache above the host reserve\".",
    "changing the system prompt breaks the cache: a full re-prefill, cache_n resets to zero.",
    "gufo has no /health endpoint: the route is read from the load_completed log — speculative, sessions, context_tokens, model.",
    "gufo model names may contain spaces, for example \"Qwen3.8 Flash Next\" — parse the substring up to sessions=.",
    "the /metrics counter llamacpp:prompt_tokens_cached_total — the count of cache-reused prompt tokens.",
    "temperature 0 gives greedy decoding, reasoning_effort none disables reasoning — the agent requests envelope.",
    "the merge_sort bench fixture has the md5 253c7ac5 — a byte edit loses the run comparability.",
    "the watchdog raises the server once a minute when the stop marker is absent; an explicit stop only by the off command.",
    "watch reads /metrics, /proc/meminfo and the hwmon temperatures; the engine logs — via podman logs -f.",
    "the smoke after a recreate makes one retry: the first request on a cold core warm-up can come back empty.",
]
QUESTIONS = [
    "How is the gufo cache built and what tiers does it consist of?",
    "What does the reuse in timings.component_cache mean and what values does it take?",
    "Why does the engine refuse two 262144 sessions on 27B?",
    "What happens to the cache when the system prompt changes?",
    "Where does gufo publish the load route and what fields does it have?",
    "How to parse the model name from load_completed?",
    "Which /metrics counter shows the cache reuse?",
    "Which request envelope gives greedy decoding without reasoning?",
    "Why pin the md5 of the bench fixture?",
    "How does the watchdog decide whether to raise the server?",
    "What data sources does watch have?",
    "Why does the smoke retry after a recreate?",
    "How is the context picked in a multi-profile?",
    "What does the disk tier give the restart-restore?",
    "What devices does rootless podman need for ROCm?",
]
SYS_SHORT = "You are an engineer-expert. Answer briefly."
RESTORE_Q1 = "Give a five-point plan."
RESTORE_Q2 = "Shrink the plan to one point."
CV_Q1 = "Give two points."
CV_Q2 = "Keep one point."
CV_Q3 = "Name the complexity of a queue."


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
                raise StructFail("timings missing from the answer — check the gufo revision "
                                 "(the windows: timings in the response body)")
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


def reuse_of(timings):
    # @returns string  # component_cache.reuse (none|live|disk); no field → none
    cc = timings.get("component_cache") or {}
    return cc.get("reuse") or "none"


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
    # @returns list     # the conversation's messages from stage1/cacheverify1
    try:
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)["messages"]
    except (OSError, ValueError, KeyError, TypeError) as e:
        raise StructFail("the state is not readable from %s: %s (the first chunk never ran?)"
                         % (path, e))


def stage_session(url, model):
    # A session of 15 turns: a doc of ~6.6k + system + Q→A, the history
    # grows (the agent_bench protocol); the total wall = the sum of the
    # turns' walls (the ref_27b_session reference in agentcheck.sh —
    # 30.44, EXP-007; the former 23.8 mixed the flash-next windows,
    # replaced 2026-11-18).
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
    # (follow-up); the verdict is only for 25k (bash), all walls printed.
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
        print("ladder %dk: turn1=%.2fs follow-up=%.2fs (reuse=%s)"
              % (k, w1, w2, reuse_of(t2)), flush=True)
    print("CHECK followup k5=%.2f k25=%.2f k100=%.2f"
          % (walls[5], walls[25], walls[100]), flush=True)


def stage_docq(url, model):
    # [doc 25k][q1] → [doc 25k][q2]: the same document in TWO independent
    # requests — q2 is fast on the live cache (the cache effect).
    doc = doc_k(25)
    m1 = [{"role": "user", "content": "%s\n[marker %s-docq]\nQuestion 1: name three data structures." % (doc, TAG)}]
    w1, _, _ = post(url, model, m1, 96, allow_retry=False)
    m2 = [{"role": "user", "content": "%s\n[marker %s-docq]\nQuestion 2: what is the complexity of a stack?" % (doc, TAG)}]
    w2, _, _ = post(url, model, m2, 64, allow_retry=False)
    print("docq: q1=%.2fs q2=%.2fs" % (w1, w2), flush=True)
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
    # After the restart: a run of the same conversation. reuse live|disk —
    # the disk tier works; none — a FAIL at the caller.
    full = load_state(state_path) + [{"role": "user", "content": RESTORE_Q2}]
    w, _, t = post(url, model, full, 64, allow_retry=True)  # the first after a recreate
    print("CHECK restore turn2=%.2f reuse=%s" % (w, reuse_of(t)), flush=True)


def cacheverify1(url, model, state_path):
    if not state_path:
        raise StructFail("LCTL_AGENT_STATE is not set — bash must provide the state file path")
    base = [{"role": "system", "content": SYS_SHORT},
            {"role": "user", "content": "%s\n[маркер %s-cv]\n%s" % (doc_k(5), TAG, CV_Q1)}]
    w1, ans, _ = post(url, model, base, 64, allow_retry=True)  # the run's first request
    w2, ans2, t2 = post(url, model,
                        base + [{"role": "assistant", "content": ans},
                                {"role": "user", "content": CV_Q2}],
                        64, allow_retry=False)
    save_state(state_path, base + [{"role": "assistant", "content": ans},
                                   {"role": "user", "content": CV_Q2},
                                   {"role": "assistant", "content": ans2}])
    print("cacheverify: turn1=%.2fs follow-up=%.2fs (reuse=%s)"
          % (w1, w2, reuse_of(t2)), flush=True)
    print("CHECK cacheverify turn2=%.2f reuse=%s" % (w2, reuse_of(t2)), flush=True)


def cacheverify2(url, model, state_path):
    full = load_state(state_path) + [{"role": "user", "content": CV_Q3}]
    w, _, t = post(url, model, full, 64, allow_retry=True)  # the first after a recreate
    print("CHECK restore turn2=%.2f reuse=%s" % (w, reuse_of(t)), flush=True)


def main(argv):
    mode = argv[0] if argv else ""
    if mode not in ("stage1", "stage2", "cacheverify1", "cacheverify2"):
        print("usage: agent_check.py <stage1|stage2|cacheverify1|cacheverify2> [port] [model]",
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
        elif mode == "stage2":
            stage2(url, model, state_path)
        elif mode == "cacheverify1":
            cacheverify1(url, model, state_path)
        else:
            cacheverify2(url, model, state_path)
    except StructFail as e:
        print("agent_check: %s" % e, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
