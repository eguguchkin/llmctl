#!/usr/bin/env python3
# Purpose: the engine×profile summary matrix from the bench JSON snapshots
#   (bench_report.py argv[1], bench/reports/<combo>.json): takes the LATEST
#   snapshot of every engine+profile combination (max by meta.date — ISO
#   strings compare lexicographically; an outdated version of a combination
#   silently loses), groups by profiles and renders the markdown tables
#   (solo/prose/session/prefill/parallel) to stdout → cmd_bench writes
#   bench/MATRIX.md after EVERY run — the matrix is always from the latest
#   local measurements. The metrics — the same definitions as in the report
#   (import bench_report): the median tok_s of solo/prose, the session
#   Σwall per pass (bench_pass 1 = the nonce'd memo, a guaranteed turn-1
#   miss; 2 = the same memo, a turn-1 hit; a legacy snapshot without
#   bench_pass → "-" until re-run), the follow-up turn 1 (a guaranteed
#   cache miss — the nonce) → s → tok/s by prompt_tokens/wall, the
#   follow-up turn 2 (the same prefix — the cache-hit latency), parallel —
#   the batch line's agg_tok_s.
#   Deterministic: dates only from meta (not clocks/mtimes), all the samples
#   sorted. The host is absent from the snapshots — it never reaches the
#   matrix.
#
# Side effects: none (reads the directory's *.json; prints: the matrix —
#   stdout, warns about broken files — stderr).
#
# Limitations/assumptions: stdlib only; a broken/non-JSON file → the
#   combination is skipped with a warn (the rest render); a scenario absent
#   from a snapshot → "-" in the cell (a partial run is honest); the
#   parallel columns — the union of n over the selected combinations (the
#   ladder is configured by --parallel); the dates of the selected snapshots
#   differ → a mark (the cross-session comparison is approximate — a warm
#   cache/warm hardware, see bench/README.md).
#
# @param 1: string      # the snapshots directory (default bench/reports)
# @stdout string       # the markdown matrix
# @stderr string       # warns about the skipped files
# @returns integer     # 0
import glob
import json
import os
import sys

import bench_report as br   # the same directory: run_rows/solo_median_toks/f2/md_table


def metrics(data):
    # The metrics of a combination — the same definitions as in the report.
    # @param 1: dict  # a snapshot (meta + the scenario lines)
    # @returns dict   # {solo, prose, sess_miss, sess_hit, prefill_s,
    #                   prefill_tps, hit_s, par}
    solo_rows, _ = br.run_rows(data.get("solo") or [])
    prose_rows, _ = br.run_rows(data.get("prose") or [])
    sess_rows, _ = br.run_rows(data.get("session") or [])
    fu = [r for r in (data.get("followup") or [])
          if r.get("error") is None and isinstance(r.get("completion_tokens"), int)]
    fu1 = next((r for r in fu if r.get("turn") == 1), None)
    fu2 = next((r for r in fu if r.get("turn") == 2), None)
    par = {r.get("n"): r.get("agg_tok_s") for r in (data.get("parallel") or [])
           if r.get("error") is None and r.get("agg_tok_s") is not None}
    tps = None
    if fu1 and fu1.get("wall_s") and fu1.get("prompt_tokens"):
        tps = fu1["prompt_tokens"] / fu1["wall_s"]   # tok/s of an honest cache miss

    def sess_sum(bench_pass):
        # Σwall of one pass (bench_pass=1 miss / 2 hit); a legacy snapshot
        # (no bench_pass — the pre-12-08 single warm session) → None: the
        # warm rows are neither a guaranteed miss nor a guaranteed hit.
        rows = [r for r in sess_rows if r.get("bench_pass") == bench_pass]
        if not rows:
            return None
        return sum(r["wall_s"] for r in rows if r.get("wall_s") is not None)

    return {
        "solo": br.solo_median_toks(solo_rows),
        "prose": br.solo_median_toks(prose_rows),
        "sess_miss": sess_sum(1),
        "sess_hit": sess_sum(2),
        "prefill_s": fu1.get("wall_s") if fu1 else None,
        "prefill_tps": tps,
        "hit_s": fu2.get("wall_s") if fu2 else None,   # the 25k prefix again — the cache-hit latency
        "par": par,
    }


def prefill_cell(m):
    # @returns string  # «12.13 → 2 060 tok/s» | «12.13 → -» | «-»
    if not m["prefill_s"]:
        return "-"
    tps = "-"
    if m["prefill_tps"]:
        tps = "{:,}".format(int(round(m["prefill_tps"]))).replace(",", " ")
    return "%s → %s tok/s" % (br.f2(m["prefill_s"]), tps)


def main(argv):
    reports = argv[0] if argv else "bench/reports"
    combos = {}   # (engine, profile) → (date, data); max by date
    skipped = []
    for fp in sorted(glob.glob(os.path.join(reports, "*.json"))):
        try:
            with open(fp, encoding="utf-8") as fh:
                data = json.load(fh)
            key = (data["meta"]["engine"], data["meta"]["profile"])
            date = data["meta"]["date"]
        except (OSError, ValueError, KeyError, TypeError):
            skipped.append(os.path.basename(fp))
            continue
        if key not in combos or date > combos[key][0]:
            combos[key] = (date, data)
    # the "session" granularity — the calendar day: minutes/hours inside a
    # day (a typical matrix session) are one comparison, not a "scatter of
    # dates"; the full ISO stamps stay in each .json's meta
    dates = sorted({d[:10] for d, _ in combos.values()})
    out = ["# bench matrix — the latest run of every combination", "",
           "- snapshot dates: %s" % (", ".join(dates) if dates else "-")]
    if len(dates) > 1:
        out.append("- WARNING: snapshot dates span several days — a cross-session "
                   "comparison is conditional (cache/warm hardware)")
    out += ["- methodology and caveats: bench/README.md", ""]
    for prof in sorted({p for _, p in combos}):
        keys = sorted(k for k in combos if k[1] == prof)
        par_ns = sorted({n for _, d in (combos[k] for k in keys)
                         for n in metrics(d)["par"]})
        head = (["engine", "solo tok/s", "prose tok/s",
                 "session miss, s", "session hit, s",
                 "25k prefill (miss), s → tok/s", "25k cache hit, s"] +
                ["par-%d tok/s" % n for n in par_ns])
        rows = []
        for eng, _ in keys:
            _, data = combos[(eng, prof)]
            m = metrics(data)
            rows.append(["%s %s%s" % (eng, data["meta"].get("version", "?"),
                                      " (CUT OFF)" if data["meta"].get("truncated") else ""),
                         br.f2(m["solo"]), br.f2(m["prose"]),
                         br.f2(m["sess_miss"]), br.f2(m["sess_hit"]),
                         prefill_cell(m), br.f2(m["hit_s"])] +
                        [br.f2(m["par"].get(n)) for n in par_ns])
        out += ["## profile %s" % prof, "", br.md_table(head, rows), ""]
    # reading the numbers — the standing caveats next to the tables (a
    # deterministic footer; the methodology — bench/README.md)
    out += ["## How to read", "",
            "- the session runs TWICE over the same memo: **miss** = a "
            "nonce'd document (turn-1 is a guaranteed cache miss), "
            "**hit** = the same memo again (turn-1 rides the prefix cache "
            "pass 1 built); turns 2-15 are warm in both. A legacy snapshot "
            "(pre-12-08, no nonce) shows \"-\" in both session columns "
            "until re-run",
            "- the 25k prefill column is a guaranteed miss (the nonce); "
            "**25k cache hit, s** is the same prefix re-sent (the "
            "follow-up turn 2) — the prompt-cache latency, not a decode "
            "metric",
            "- multi-slot profiles do not beat the solo profiles at parallel-2 — "
            "the multi-slot win appears at parallel-4",
            "- engines that emit no reuse marker (\"-\") are still measured "
            "honestly — the nonce guarantees the miss without the marker; "
            "a \"live\" on turn 2 additionally confirms the live cache",
            "- prefill: s → tok/s = prompt_tokens/wall of turn 1 (a guaranteed "
            "cache miss); the methodology and the cache trap — "
            "bench/README.md", ""]
    sys.stdout.write("\n".join(out) + "\n")
    for name in skipped:
        sys.stderr.write("bench_matrix: %s — non-JSON/broken, skipped\n" % name)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
