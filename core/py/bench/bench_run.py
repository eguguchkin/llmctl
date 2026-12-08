#!/usr/bin/env python3
# Purpose: the bench scenario runner (stage 7; cmd_bench calls it once per
#   scenario) — HTTP transport on a curl subprocess (the battery's faux
#   seam), the comparability envelope (temperature 0, reasoning_effort
#   "none" — a thinking model (inkling2) writes a short thought even at
#   "none": the followup budgets fit thought+answer), a
#   line-per-measurement JSONL journal, the run deadline LCTL_BENCH_MAX_S
#   (bash passes the epoch; checked BEFORE EVERY request — the runner
#   appends the truncated marker and exits rc 0, bash skips the remaining
#   scenarios). Medians/tables are bench_report's job.
#
# Scenarios (argv[1]):
#   solo      — warm-up (1 unmeasured request, max_tokens 16; cold cores —
#               the F15 lesson, the line is not written) + RUNS timed runs
#               on the canon fixture
#               (argv[7]), max_tokens 400;
 #   prose     — RUNS runs of "Write a detailed essay on the history of writing",
#               max_tokens 400;
#   session   — a 15-turn agent session (a document of 16 NEUTRAL facts of
#               the LLM-infrastructure domain ×11 ≈ 35k chars ≈ 6.6k tok —
#               byte-for-byte identical on every engine = the prefill
#               comparison canon; the facts/questions are literals of this
#               file and pass the R6 grep),
#               max_tokens 128, a line per turn;
#   followup  — the follow-up cache: turn1 (a ~25k tok document + a question,
#               max_tokens 300) → turn2 (a follow-up, max_tokens 128); the
#               lines are k=25, turn=1|2;
#   parallel  — N simultaneous POSTs (ThreadPoolExecutor; I/O threads, the
#               children are curl) alternating prose/fixture, max_tokens 300;
#               ONE batch line.
#
# A measurement line (the key order is the report contract):
#   {"scenario","run"|"turn"|"n","wall_s","prompt_tokens","completion_tokens",
#    "tok_s","timings","error"} — timings = the response's timings body
#   VERBATIM (the engine has none → null); empty content with a non-empty
#   reasoning_content (a thinking model ended its turn in the thought)
#   measures with answer_source=reasoning in the row; no usage / both empty
#   → an error line + a warn to stderr, the run skipped (medians over the
#   successful ones).
#
# Side effects: http generation requests to 127.0.0.1:<port>; an append to
#   <out>.jsonl; nothing else.
#
# Limitations/assumptions: stdlib only; the server is already healthy (the
#   core gate); a failed session turn aborts the scenario (a history
#   without an answer is not reproducible — an honest partiality instead of
#   invented turns); wall is time.time() around curl (parsing included —
#   the noise is below the engine's spread); a non-JSON answer → an error
#   line. Broken arguments → rc 2 (usage).
#
# @param 1: solo|prose|session|followup|parallel
 # @param 2: /^[0-9]+$/        # the server port
 # @param 3: string            # the model id (the core: the engine_bench_model hook or cur_model)
 # @param 4: /^[0-9]+$/        # runs (solo/prose); session/followup ignore it
 # @param 5: /^[0-9]+$/        # deadline — the epoch seconds of the run deadline
 # @param 6: string            # the out.jsonl path (append)
 # @param 7: string            # the fixture path (solo only)
# @returns integer            # 0 — the run reached the end or was cut off by
#                             # the deadline; 2 — broken arguments
import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

PROSE_PROMPT = "Write a detailed essay on the history of writing"
WARM_PROMPT = "Answer with one sentence: bench warm-up"
FOLLOWUP_MARKER = "lctl-bench-25k"
FOLLOWUP_Q1 = "List the key data structures."
FOLLOWUP_Q2 = "Now the main limitation, in one sentence."
SESSION_SYS = ("You are an LLM-infrastructure engineer. Answer from the memo, "
               "briefly, without reasoning.")
# Timeouts by class (the request budget of a long prefill / short ones):
TIMEOUTS = {"warm": 120, "solo": 300, "prose": 300, "session": 1200,
            "followup": 600, "parallel": 300}

# The 16 neutral session facts — the common LLM-infrastructure domain, NO
# engine/machine/IP names: identical prompt bytes = identical prefill = the
# engine comparison canon (decision 2026-11-22, task 7.1; the core hygiene
# grep).
FACTS = [
    "KV-cache stores the attention states of processed tokens: reusing the prefill saves both time and memory.",
    "weight quantization shrinks the model at the cost of accuracy: the formats differ in the bitness of the matrix and the block.",
    "speculative decoding proposes draft tokens with a small model, and the large one verifies them in a single pass.",
    "batching merges requests into one generation step: the throughput grows, the latency of a single request — not necessarily.",
    "rootless containers run the server without superuser privileges; device access is granted through the user's groups.",
    "prefill processes the whole prompt at once, decode emits tokens one by one — the phases have different load profiles.",
    "the tokenizer maps text to identifiers: the length in tokens depends on the language and the domain, not on the character count.",
    "the context window bounds the total size of the prompt and the answer; exceeding it leads to a refusal or truncation.",
    "paging splits the KV-cache into pages: fragmentation drops, but the overhead of the mapping tables grows.",
    "queue requests smooth the peaks: the position in the queue is visible in the per-request latency under serial execution.",
    "the disk-tier cache survives a server restart: the first turn of a conversation is restored faster than a full prefill.",
    "greedy decoding at zero temperature gives a deterministic answer — the basis for comparable engine measurements.",
    "a repeated turn of the same conversation may hit a live cache: wall drops although the generation rate did not change.",
    "the system prompt participates in the cache key: changing it resets the prefill reuse of the conversation.",
    "the aggregate rate of a parallel load can exceed the solo rate; the interpretation depends on the execution route.",
    "the request timeout should be scaled to the generation length: a long answer on a slow engine is more honestly cut off by a limit.",
]
SESSION_QUESTIONS = [
    "What does KV-cache store and why is it needed?",
    "What does weight quantization give and what does it pay?",
    "How does speculative decoding work?",
    "What does batching give and what does it risk for latency?",
    "Why is a rootless container safer and what does it need from the groups?",
    "How does prefill differ from decode in load profile?",
    "Why is the prompt length in tokens not equal to the character count?",
    "What happens when the context window overflows?",
    "How does paging change the economics of the KV-cache?",
    "How does queue requests affect latency under serial execution?",
    "What does the disk cache tier give after a restart?",
    "Why does comparable measurement need greedy decoding at zero temperature?",
    "Why does the wall of a repeated turn drop without the generation rate growing?",
    "What happens to the cache when the system prompt changes?",
    "Why must the parallel-load aggregate not be read without knowing the route?",
]
SESSION_DOC_SYS = ("You are an engineer-expert. Answer from the memo, briefly, without reasoning.")
UNIT = ("Describe in detail the structure of a linked list, a stack and a queue, with examples "
        "of operations and the complexity of each operation. ")


def warn(msg):
    # @param 1: string  # text
    # @returns integer # always 0 — printing only
    print("WARN: %s" % msg, file=sys.stderr, flush=True)


class Journal:
    """The JSONL measurement journal: append mode (a rerun without bash's
    overwrite does not corrupt the file), a flush per line (a partial run
    is visible)."""

    def __init__(self, path):
        self.fh = open(path, "a", encoding="utf-8")

    def measure(self, **kw):
        # A measurement line: the fixed key order — the bench_report contract.
        row = {"scenario": kw["scenario"]}
        for key in ("run", "turn", "k", "n", "bench_pass"):
            if key in kw:
                row[key] = kw[key]
        row.update({"wall_s": kw.get("wall_s"), "prompt_tokens": kw.get("prompt_tokens"),
                    "completion_tokens": kw.get("completion_tokens"),
                    "tok_s": kw.get("tok_s"), "timings": kw.get("timings"),
                    "error": kw.get("error")})
        for key in ("sum_completion_tokens", "agg_tok_s", "walls_s", "fails", "answer_source"):
            if key in kw:
                row[key] = kw[key]
        self.fh.write(json.dumps(row, ensure_ascii=False) + "\n")
        self.fh.flush()

    def truncated(self):
        # The deadline cut-off marker — bash skips the remaining scenarios
        # by it; bench_report puts the mark in the report.
        self.fh.write('{"truncated":true,"reason":"deadline"}\n')
        self.fh.flush()


def deadline_hit(deadline, jl):
    # @returns bool  # True — the deadline passed: the marker appended, the
    #   caller finishes the scenario (rc 0 — not an error)
    if time.time() > deadline:
        jl.truncated()
        return True
    return False


def post(port, model, messages, max_tokens, timeout):
    # One request: a curl subprocess (-m by the scenario class), the
    # temperature 0 + reasoning_effort none envelope.
    #
    # @returns (ok, wall_s, ptok, ctok, timings, content, err, answer_source)
    #   ok=False → ptok/ctok/timings/content = None, err — the reason (the
    #   warn and the error line are the caller's); answer_source is
    #   "reasoning" when the content span stayed empty and the model's
    #   reasoning span carried the turn (the wall and the usage stay valid),
    #   else None
    body = json.dumps({"model": model, "messages": messages, "max_tokens": max_tokens,
                       "temperature": 0, "reasoning_effort": "none"}).encode()
    t0 = time.time()
    try:
        p = subprocess.run(
            ["curl", "-fsS", "-m", str(timeout), "-H", "Content-Type: application/json",
             "--data-binary", "@-", "http://127.0.0.1:%s/v1/chat/completions" % port],
            input=body, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    except OSError as e:
        return False, time.time() - t0, None, None, None, None, "curl did not start: %s" % e, None
    wall = time.time() - t0
    if p.returncode != 0 or not p.stdout.strip():
        return False, wall, None, None, None, None, "curl rc=%s (no answer)" % p.returncode, None
    try:
        d = json.loads(p.stdout.decode("utf-8", "replace"))
    except ValueError:
        return False, wall, None, None, None, None, "the answer is not JSON (broken body)", None
    usage = d.get("usage") or {}
    ctok = usage.get("completion_tokens")
    if not isinstance(ctok, int):
        return False, wall, None, None, None, None, "usage.completion_tokens missing from the answer", None
    ptok = usage.get("prompt_tokens")
    if not isinstance(ptok, int):
        ptok = 0
    try:
        message = d["choices"][0]["message"]
    except (KeyError, IndexError, TypeError):
        message = None
    content = message.get("content") if isinstance(message, dict) else None
    timings = d.get("timings") if isinstance(d.get("timings"), dict) else None
    if not (content or "").strip():
        reasoning = message.get("reasoning_content") if isinstance(message, dict) else None
        if (reasoning or "").strip():
            return True, wall, ptok, ctok, timings, reasoning, None, "reasoning"
        return False, wall, ptok, ctok, None, None, "empty content in the answer", None
    return True, wall, ptok, ctok, timings, content, None, None


def measure_line(port, model, messages, max_tokens, timeout, jl, **kw):
    # One measurement + a journal line. @returns (ok, content) — ok=False:
    # the run skipped (the error line + the warn written).
    scenario = kw.pop("scenario")
    ok, wall, ptok, ctok, timings, content, err, src = post(port, model, messages, max_tokens, timeout)
    row = dict(scenario=scenario, wall_s=round(wall, 3),
               prompt_tokens=ptok if ok else None,
               completion_tokens=ctok if ok else None,
               tok_s=round(ctok / wall, 2) if ok and wall > 0 else None,
               timings=timings if ok else None,
               error=err)
    if src == "reasoning":
        row["answer_source"] = "reasoning"
    jl.measure(**row, **kw)
    if not ok:
        warn("%s: the run failed (%s) — skipped" % (scenario, err))
    elif src == "reasoning":
        warn("%s: the turn ended in the reasoning span (no content) — "
             "measured with answer_source=reasoning" % scenario)
    return ok, content


def scen_solo(port, model, runs, deadline, out, fixture_path):
    jl = Journal(out)
    if deadline_hit(deadline, jl):
        return
    # warm-up: 1 unmeasured request (the line is not written; a failure — a warn)
    _, _, _, _, _, _, err, _ = post(port, model, [{"role": "user", "content": WARM_PROMPT}],
                                 16, TIMEOUTS["warm"])
    if err:
        warn("the warm-up failed (%s) — the first scenario's numbers may be understated" % err)
    try:
        with open(fixture_path, encoding="utf-8") as fh:
            prompt = fh.read()
    except OSError as e:
        warn("the fixture is unreadable (%s) — scenario skipped" % e)
        return
    msgs = [{"role": "user", "content": prompt}]
    for i in range(1, runs + 1):
        if deadline_hit(deadline, jl):
            return
        measure_line(port, model, msgs, 400, TIMEOUTS["solo"], jl,
                     scenario="solo", run=i)


def scen_prose(port, model, runs, deadline, out):
    jl = Journal(out)
    msgs = [{"role": "user", "content": PROSE_PROMPT}]
    for i in range(1, runs + 1):
        if deadline_hit(deadline, jl):
            return
        measure_line(port, model, msgs, 400, TIMEOUTS["prose"], jl,
                     scenario="prose", run=i)


def scen_session(port, model, deadline, out):
    # 15 turns × 2 passes over the SAME memo document (the facts ×11,
    # ~35k chars ≈ 6.6k tok, + system + the growing history):
    #   pass 1 — the memo carries a per-run NONCE: turn-1 is a guaranteed
    #            cache miss (the cold session);
    #   pass 2 — the same memo bytes again: turn-1 hits the prefix cache
    #            built by pass 1 (the warm session); turns 2-15 are warm
    #            in both passes (the growing history reuses the prefix).
    # The rows carry bench_pass=1|2 — the report/matrix render miss/hit.
    # A failed turn — a warn + the pass stops (a history without an answer
    # is not reproducible; the turns up to the failure are honest in the
    # report); pass 2 runs only if pass 1 completed (a hit on a partial
    # prefix is not the metric).
    jl = Journal(out)
    doc = "\n".join("Fact %d: %s" % (i + 1, f) for i, f in enumerate(FACTS)) * 11
    nonce = "lctl-bench session run %d" % time.time_ns()
    memo = "session memo %s\n%s" % (nonce, doc)
    for pass_no in (1, 2):
        msgs = [{"role": "system", "content": SESSION_SYS},
                {"role": "user", "content":
                 "Here is the working memo:\n%s\n\nAnswer the questions only from it." % memo}]
        stopped = False
        for i, q in enumerate(SESSION_QUESTIONS, 1):
            if deadline_hit(deadline, jl):
                return
            full = msgs + [{"role": "user", "content": q}]
            ok, ans = measure_line(port, model, full, 128, TIMEOUTS["session"], jl,
                                   scenario="session", turn=i, bench_pass=pass_no)
            if not ok:
                warn("session: pass %d turn %d failed — the pass stopped (partial)"
                     % (pass_no, i))
                stopped = True
                break
            msgs = full + [{"role": "assistant", "content": ans}]
        if stopped:
            return


def scen_followup(port, model, deadline, out):
    jl = Journal(out)
    doc = UNIT * (25 * 40)   # ~25k tok: the unit × 40 × 25 (the agent_check port)
    # A per-run nonce as the FIRST bytes of the prompt — guarantees the
    # turn-1 cache miss: the disk cache tier remembers byte-identical
    # documents across runs/restarts, and a unique prefix invalidates the
    # whole prompt's prefix cache. The length stays constant (noise) and
    # the bytes are unique per run — the cross-engine comparison is by
    # tok/s, not by bytes.
    nonce = "lctl-bench run %d" % time.time_ns()
    base = [{"role": "system", "content": SESSION_DOC_SYS},
            {"role": "user", "content":
             "%s\n%s\n[marker %s]\n%s" % (nonce, doc, FOLLOWUP_MARKER, FOLLOWUP_Q1)}]
    if deadline_hit(deadline, jl):
        return
    ok1, ans = measure_line(port, model, base, 300, TIMEOUTS["followup"], jl,
                            scenario="followup", k=25, turn=1)
    if not ok1:
        warn("followup: turn1 failed — turn2 skipped")
        return
    if deadline_hit(deadline, jl):
        return
    measure_line(port, model,
                 base + [{"role": "assistant", "content": ans},
                         {"role": "user", "content": FOLLOWUP_Q2}],
                 128, TIMEOUTS["followup"], jl, scenario="followup", k=25, turn=2)


def scen_parallel(port, model, n, deadline, out, fixture_path):
    # N simultaneous POSTs alternating prose/fixture (odd — prose); ONE batch
    # line. The deadline is checked before the batch starts: the started
    # requests run to completion (the timeout bounds them), honest walls are
    # published.
    jl = Journal(out)
    if deadline_hit(deadline, jl):
        return
    try:
        with open(fixture_path, encoding="utf-8") as fh:
            fixture_text = fh.read()
    except OSError as e:
        warn("the fixture is unreadable (%s) — scenario skipped" % e)
        return
    payloads = []
    for i in range(1, n + 1):
        text = PROSE_PROMPT if i % 2 == 1 else fixture_text
        payloads.append(json.dumps({"model": model,
                                    "messages": [{"role": "user", "content": text}],
                                    "max_tokens": 300, "temperature": 0,
                                    "reasoning_effort": "none"}).encode())

    def one(body):
        t0 = time.time()
        try:
            p = subprocess.run(
                ["curl", "-fsS", "-m", str(TIMEOUTS["parallel"]), "-H",
                 "Content-Type: application/json", "--data-binary", "@-",
                 "http://127.0.0.1:%s/v1/chat/completions" % port],
                input=body, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        except OSError:
            return time.time() - t0, None
        wall = time.time() - t0
        if p.returncode != 0 or not p.stdout.strip():
            return wall, None
        try:
            d = json.loads(p.stdout.decode("utf-8", "replace"))
        except ValueError:
            return wall, None
        ctok = (d.get("usage") or {}).get("completion_tokens")
        return wall, ctok if isinstance(ctok, int) else None

    t0 = time.time()
    with ThreadPoolExecutor(max_workers=n) as ex:
        results = list(ex.map(one, payloads))
    batch = time.time() - t0
    walls = [round(w, 2) for w, _ in results]
    toks = [c for _, c in results if c is not None]
    fails = n - len(toks)
    if fails:
        warn("parallel-%d: %d of %d requests failed (curl/usage)" % (n, fails, n))
    jl.measure(scenario="parallel", n=n, wall_s=round(batch, 3),
               prompt_tokens=None,
               completion_tokens=sum(toks),
               tok_s=None,
               timings=None, error=None,
               sum_completion_tokens=sum(toks),
               agg_tok_s=round(sum(toks) / batch, 2) if batch > 0 else None,
               walls_s=walls, fails=fails)


def main(argv):
    usage = ("usage: bench_run.py <solo|prose|session|followup|parallel> "
             "<port> <model> <runs> <deadline_epoch> <out.jsonl> [fixture]")
    if len(argv) < 6:
        print(usage, file=sys.stderr)
        return 2
    scenario, port, model, runs_s, deadline_s, out = argv[:6]
    fixture = argv[6] if len(argv) > 6 else ""
    if scenario not in ("solo", "prose", "session", "followup", "parallel"):
        print(usage, file=sys.stderr)
        return 2
    if not (port.isdigit() and runs_s.isdigit() and deadline_s.isdigit()):
        print(usage, file=sys.stderr)
        return 2
    if scenario == "solo" and not fixture:
        print("bench_run: solo requires the fixture path (argv[7])", file=sys.stderr)
        return 2
    deadline = float(deadline_s)
    if scenario == "solo":
        scen_solo(port, model, int(runs_s), deadline, out, fixture)
    elif scenario == "prose":
        scen_prose(port, model, int(runs_s), deadline, out)
    elif scenario == "session":
        scen_session(port, model, deadline, out)
    elif scenario == "followup":
        scen_followup(port, model, deadline, out)
    else:
        if not fixture:
            print("bench_run: parallel requires the fixture path (argv[7])", file=sys.stderr)
            return 2
        scen_parallel(port, model, int(runs_s), deadline, out, fixture)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
