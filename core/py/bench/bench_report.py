#!/usr/bin/env python3
# Purpose: render the bench markdown report (stage 7) from a directory of
#   JSONL measurements by bench_run.py + the env header. DETERMINISTIC: the
#   date is B_TS from env (not python's clock), any inputs → the same report
#   byte-for-byte (the battery's snapshot test against the golden fixture).
#   Sections: solo decode (the canon fixture), prose, the 15-turn session +
#   follow-up cache, parallel load, the adapter's engine metrics
#   (extras.json), conclusion. The report — only numbers from
#   usage/wall/timings: no invented fields and no route interpretation (the
#   FIFO/slots labels belong to the adapter/a human). A scenario's missing
#   JSONL → "not run" (a partial run is honest); the truncation marker → the
#   cut-off mark.
#
# Side effects: printing (the report — stdout, one "brief: …" line — stderr
#   as the terminal summary table); argv[1] given → a JSON snapshot of the
#   measurements next to the report (<combo>.json for bench_matrix.py: meta
#   from env + the scenario lines verbatim + extras).
#
# Limitations/assumptions: stdlib only; the env B_TS/B_ENGINE/B_VERSION/
#   B_PROFILE/B_MODEL/B_MD5/B_PARAMS are set by cmd_bench (the empty ones
#   render as "?" — the template does not fall); LCTL_BENCH_MAX_S — the run
#   limit in the header (default 3600). extras.json: no file → "not
#   provided by the adapter", non-JSON/empty → "the adapter returned
#   non-JSON (skipped)", an object → "key: value" in order (None → "-").
#
 # @param 1: string      # the measurements directory (solo.jsonl, prose.jsonl, …,
#                        parallel-*.jsonl, extras.json)
# @param 2: string      # OPTIONAL path of the JSON snapshot (absent → not
#                        written; the golden pin calls with one argument)
# @stdout string       # the markdown report
# @stderr string       # the "brief: …" line
# @returns integer     # 0
import glob
import json
import os
import sys

FIXTURE_NAME = "merge_sort_thinking_off.txt"
MAX_S = os.environ.get("LCTL_BENCH_MAX_S") or "3600"


def env(key):
     # @param 1: string     # the header variable name
     # @returns string     # the value; empty → "?" (the template over a fall)
    v = os.environ.get(key) or ""
    return v if v else "?"


def median(vals):
     # @param 1: list[float]  # a non-empty list
     # @returns float         # the median (an even N — the mean of the two middles)
    s = sorted(vals)
    n = len(s)
    if n % 2:
        return s[n // 2]
    return (s[n // 2 - 1] + s[n // 2]) / 2


def f2(v):
     # @returns string  # a number with 2 decimals; None → "-"
    return "-" if v is None else "%.2f" % v


def scenario_files(scenario, runs_dir):
    # @param 1: string  # "solo"/… or "parallel*" (the batch glob)
    # @returns list[string]  # the jsonl paths (the sort: parallel by N — the
    #   single-digit names, the glob order is enough)
    if scenario == "parallel*":
        return sorted(glob.glob(os.path.join(runs_dir, "parallel-*.jsonl")))
    path = os.path.join(runs_dir, scenario + ".jsonl")
    return [path] if os.path.exists(path) else []


def load(scenario, runs_dir):
     # @returns list[dict]  # the measurement lines (no file → [])
    rows = []
    for fp in scenario_files(scenario, runs_dir):
        try:
            with open(fp, encoding="utf-8") as fh:
                for line in fh:
                    line = line.strip()
                    if not line:
                        continue
                    try:
                        rows.append(json.loads(line))
                    except ValueError:
                        continue
        except OSError:
            continue
    return rows


def file_exists(scenario, runs_dir):
     # @returns bool  # the scenario's jsonl exists (even if empty/cut off)
    return bool(scenario_files(scenario, runs_dir))


def truncated_any(runs_dir):
     # @returns bool  # the deadline truncation marker is in at least one jsonl
    for fp in glob.glob(os.path.join(runs_dir, "*.jsonl")):
        try:
            with open(fp, encoding="utf-8") as fh:
                if '"truncated":true' in fh.read():
                    return True
        except OSError:
            continue
    return False


def md_table(headers, rows):
    # @param 1: list[string]        # the column headers
    # @param 2: list[list[string]]  # the rows (already formatted)
    # @stdout-part string           # a markdown table
    out = ["| " + " | ".join(headers) + " |",
           "|---" * len(headers) + "|"]
    for r in rows:
        out.append("| " + " | ".join(str(c) for c in r) + " |")
    return "\n".join(out)


def run_rows(rows):
    # Solo/prose: the successful run lines + the skip counter. A measurement
    # line is recognized by an integer completion_tokens (the truncated
    # marker is not a measurement).
    # @returns (list[dict], int)  # (the ok lines by run, the error-line count)
    ok = [r for r in rows
          if r.get("error") is None and isinstance(r.get("completion_tokens"), int)]
    bad = len(rows) - len(ok)
    return sorted(ok, key=lambda r: r.get("run") or 0), bad


def solo_median_toks(rows):
     # @returns float|None  # the median decode tok/s of the successful runs
    vals = [r["tok_s"] for r in rows if r.get("tok_s") is not None]
    return median(vals) if vals else None


def scen_table(runs_dir, name, title, brief_parts):
    # The solo/prose section (the columns run/wall/prompt/completion/tok_s +
    # the median).
    # @returns string  # the section markdown
    rows, _ = run_rows(load(name, runs_dir))
    head = "## %s\n" % title
    if not file_exists(name, runs_dir):
        return head + "\nnot run\n"
    if not rows:
        return head + "\nnot run (no successful runs)\n"
    t = [md_table(
        ["run", "wall,s", "prompt", "completion", "decode tok/s"],
        [[r.get("run"), f2(r.get("wall_s")), r.get("prompt_tokens"),
          r.get("completion_tokens"), f2(r.get("tok_s"))] for r in rows])]
    med_w = median([r["wall_s"] for r in rows if r.get("wall_s") is not None])
    med_t = solo_median_toks(rows)
    t.append("")
    t.append("median: wall %ss | decode %s tok/s (over %d runs)"
             % (f2(med_w), f2(med_t), len(rows)))
    brief_parts.append("%s: %s tok/s (median)" % (name, f2(med_t)))
    return head + "\n" + "\n".join(t) + "\n"


def reuse_of(timings):
 # @returns string  # component_cache.reuse; absent → "-"
    cc = (timings or {}).get("component_cache") or {}
    return cc.get("reuse") or "-"


def scen_session(runs_dir, brief_parts):
    # Section 3: the session — two passes over the same memo (bench_pass
    # 1 = a nonce'd memo, turn-1 MISS; 2 = the same memo, turn-1 HIT; a
    # line per turn, prompt_ms/reuse — from the timings verbatim) + the
    # follow-up cache (turn1 miss / turn2 hit). Legacy rows (no
    # bench_pass — the pre-12-08 single warm session) render as one
    # "legacy" table.
    head = "## 3. Agent session (15 turns ×2: miss → hit) + follow-up cache\n"
    rows, _ = run_rows(load("session", runs_dir))
    if not file_exists("session", runs_dir):
        body = "not run\n"
    elif not rows:
        body = "not run (no successful runs)\n"
    else:
        legacy = [r for r in rows if r.get("bench_pass") is None]
        t = []
        specs = [("pass 1 — the nonce'd memo (turn-1 miss)",
                  [r for r in rows if r.get("bench_pass") == 1]),
                 ("pass 2 — the same memo (turn-1 hit)",
                  [r for r in rows if r.get("bench_pass") == 2])]
        if legacy:
            specs.append(("legacy — a single warm session (no nonce, pre-12-08)", legacy))
        for title, pr in specs:
            if not pr:
                continue
            t.append("**%s**\n" % title)
            t.append(md_table(
                ["turn", "wall,s", "prompt", "completion", "tok/s", "prompt_ms*", "reuse*"],
                [[r.get("turn"), f2(r.get("wall_s")), r.get("prompt_tokens"),
                  r.get("completion_tokens"), f2(r.get("tok_s")),
                  (r.get("timings") or {}).get("prompt_ms", "-"),
                  reuse_of(r.get("timings"))] for r in pr]))
            total = sum(r["wall_s"] for r in pr if r.get("wall_s") is not None)
            t.append("")
            t.append("total: %d turn(s), wall summed %ss" % (len(pr), f2(total)))
            thought = [str(r.get("turn")) for r in pr if r.get("answer_source") == "reasoning"]
            if thought:
                t.append("turn(s) %s ended in the reasoning span (answer_source=reasoning): "
                         "the wall and the usage are the turn's, the carried answer is "
                         "the thought" % ", ".join(thought))
            t.append("")
            bp = pr[0].get("bench_pass")
            brief_parts.append("session %s %.2fs"
                               % (("pass%d" % bp) if bp else "legacy", total))
        t.append("* from the engine timings; \"-\" — the engine sent no timings")
        body = "\n".join(t) + "\n"
    fu_rows = [r for r in load("followup", runs_dir)
               if r.get("error") is None and isinstance(r.get("completion_tokens"), int)]
    fu1 = next((r for r in fu_rows if r.get("turn") == 1), None)
    fu2 = next((r for r in fu_rows if r.get("turn") == 2), None)
    if not file_exists("followup", runs_dir):
        fu = "follow-up 25k: not run\n"
    elif fu1 is None:
        fu = "follow-up 25k: not run (no successful runs)\n"
    else:
        mark = ",".join(t for t, r in (("1", fu1), ("2", fu2))
                        if r is not None and r.get("answer_source") == "reasoning")
        fu = ("follow-up 25k: prefill miss (turn 1, the per-run nonce "
              "prefix)=%ss | the same prefix again (turn 2, cache "
              "hit)=%ss | reuse=%s%s\n" % (
            f2(fu1.get("wall_s")), f2(fu2.get("wall_s")) if fu2 else "-",
            reuse_of(fu2.get("timings")) if fu2 else "-",
            " — turn %s answered in the reasoning span" % mark if mark else ""))
    return head + "\n" + body + "\n" + fu


def scen_parallel(runs_dir, solo_med, brief_parts):
    # Section 4: the parallel load — one line per batch; % of solo =
    # agg/solo-median (the route interpretation is NOT the core: numbers
    # without labels).
    head = "## 4. Parallel load\n"
    rows = [r for r in load("parallel*", runs_dir)
            if r.get("error") is None and isinstance(r.get("completion_tokens"), int)]
    if not file_exists("parallel*", runs_dir):
        return head + "\nnot run\n"
    if not rows:
        return head + "\nnot run (no successful runs)\n"
    rows = sorted(rows, key=lambda r: r.get("n") or 0)
    t = [md_table(
        ["N", "wall,s", "Σtok", "aggregate tok/s", "% of solo", "per-request walls,s"],
        [[r.get("n"), f2(r.get("wall_s")), r.get("sum_completion_tokens"),
          f2(r.get("agg_tok_s")),
          ("%.0f%%" % (r["agg_tok_s"] / solo_med * 100))
          if r.get("agg_tok_s") is not None and solo_med else "-",
          ", ".join("%.2f" % w for w in r.get("walls_s") or []) or "-"] for r in rows])]
    for r in rows:
        brief_parts.append("parallel %d: %s tok/s"
                           % (r.get("n"), f2(r.get("agg_tok_s"))))
    return head + "\n" + "\n".join(t) + "\n"


def scen_extras(runs_dir):
    # The "Engine metrics (adapter)" section: extras.json as one JSON line
    # → "key: value" in order; no hook/file → an honest mark.
    head = "## Engine metrics (adapter)\n"
    if not os.path.exists(os.path.join(runs_dir, "extras.json")):
        return head + "\n- not provided by the adapter\n"
    data = extras_data(runs_dir)
    if not isinstance(data, dict):
        return head + "\n- the adapter returned non-JSON (skipped)\n"
    lines = []
    for k, v in data.items():
        lines.append("- %s: %s" % (k, "-" if v is None else v))
    return head + "\n" + ("\n".join(lines) if lines else "- no data") + "\n"


def extras_data(runs_dir):
 # @returns dict|None  # extras.json: dict → verbatim; absent/non-JSON → None
    path = os.path.join(runs_dir, "extras.json")
    if not os.path.exists(path):
        return None
    try:
        with open(path, encoding="utf-8") as fh:
            data = json.load(fh)
    except (OSError, ValueError):
        return None
    return data if isinstance(data, dict) else None


def snapshot(runs_dir, path):
    # The JSON snapshot of the measurements for bench_matrix.py: the
    # scenario lines verbatim (no recalculations — the number rendering
    # lives in bench_matrix), meta — from env. Deterministic by the same
    # inputs as the report.
    # @param 1: string  # the measurements directory
    # @param 2: string  # the write path (<combo>.json)
    data = {
        "meta": {"date": env("B_TS"), "engine": env("B_ENGINE"),
                 "version": env("B_VERSION"), "profile": env("B_PROFILE"),
                 "model": env("B_MODEL"), "fixture_md5": env("B_MD5"),
                 "params": env("B_PARAMS"), "truncated": truncated_any(runs_dir)},
        "solo": load("solo", runs_dir),
        "prose": load("prose", runs_dir),
        "session": load("session", runs_dir),
        "followup": load("followup", runs_dir),
        "parallel": load("parallel*", runs_dir),
        "extras": extras_data(runs_dir),
    }
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1, sort_keys=True)
        fh.write("\n")


def main(argv):
    if len(argv) < 1:
        print("usage: bench_report.py <runs_dir> [out.json]", file=sys.stderr)
        return 2
    runs_dir = argv[0]
    solo_rows, _ = run_rows(load("solo", runs_dir))
    solo_med = solo_median_toks(solo_rows)
    brief = []
    parts = [
        "# bench %s %s — profile %s" % (env("B_ENGINE"), env("B_VERSION"), env("B_PROFILE")),
        "",
        "- date: %s | engine: %s (version %s)" % (env("B_TS"), env("B_ENGINE"), env("B_VERSION")),
        "- profile: %s | model: %s" % (env("B_PROFILE"), env("B_MODEL")),
        "- fixture: %s (md5 %s)" % (FIXTURE_NAME, env("B_MD5")),
        "- parameters: %s | run limit: %ss" % (env("B_PARAMS"), MAX_S),
    ]
    if truncated_any(runs_dir):
        parts += ["", "RUN CUT OFF BY THE LIMIT — partial numbers"]
    parts += ["", scen_table(runs_dir, "solo",
                             "1. Solo decode (canon fixture, reasoning off)", brief),
              scen_table(runs_dir, "prose", "2. Short prose request", brief),
              scen_session(runs_dir, brief),
              scen_parallel(runs_dir, solo_med, brief),
              scen_extras(runs_dir),
              "## Conclusion",
              "",
              "> (filled in by a human after the run)"]
    sys.stdout.write("\n".join(parts) + "\n")
    if len(argv) > 1:
        snapshot(runs_dir, argv[1])   # <combo>.json for bench_matrix.py
    if brief:
        sys.stderr.write("brief: " + " | ".join(brief) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
