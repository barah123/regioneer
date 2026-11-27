"""Zero-versus-missing applied to a RUN rather than to a count.

The first five-habitat run completed, printed two summary tables, and both looked like ordinary
output. It was not: 95 of 101 runnable panels had failed with "Not an <observation>." and were
recorded as generic resolve() try-errors, and the 6 rows that "succeeded" did so only because they
had no amplification on either side and never reached the code path that would have failed too.
A table built from the survivors of that bug is indistinguishable, by eye, from a table built from
a real result - which is why the defect correlates with informativeness rather than announcing
itself: it selects for exactly the panels with nothing to say.

This script is the independent check against that class of failure, run on the OUTPUT FILE rather
than trusted from whatever the generating script printed to its own log. It refuses to summarise
when any row errored for a reason that was not anticipated by the runner's own vocabulary of
refusals (panels_validate, reference_store), and it reports every stage's count rather than only
the ones that are convenient.
"""
import csv, sys

PATH = "results/a3_1/five_habitat_run.tsv"   # default: the complete-genome tier's output
EXPLAINED_REFUSAL = {"panels_validate", "reference_store"}
RESOLVED = {"resolve_only", "abstain"}


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else PATH
    rows = list(csv.DictReader(open(path), delimiter="\t"))
    n = len(rows)
    by_stage = {}
    for r in rows:
        by_stage.setdefault(r["stage"], []).append(r)
    print("n_attempted = %d" % n)
    for stage in sorted(by_stage):
        print("  %-20s %d" % (stage, len(by_stage[stage])))

    errored = by_stage.get("resolve", [])
    if errored:
        print("\n*** REFUSING TO SUMMARISE ***")
        print("%d of %d rows (%.1f%%) failed with an unexplained error, not a stated refusal."
              % (len(errored), n, 100 * len(errored) / n))
        print("A table built from the rest would look clean while describing only the panels")
        print("that happened not to hit the error. Fix the cause before trusting anything below.\n")
        for r in errored[:10]:
            print("  %-10s %-32s %s" % (r["habitat"], r["target"], r["note"][:100]))
        if len(errored) > 10:
            print("  ... and %d more" % (len(errored) - 10))
        return 1

    resolved = sum(1 for r in rows if r["stage"] in RESOLVED)
    refused = sum(1 for r in rows if r["stage"] in EXPLAINED_REFUSAL)
    print("\nNo unexplained errors. n_resolved=%d  n_refused_with_reason=%d  (sum=%d of %d)"
          % (resolved, refused, resolved + refused, n))

    print("\nby habitat and stage:")
    habs = sorted({r["habitat"] for r in rows})
    stages = sorted(by_stage)
    print("  %-22s" % "habitat", end="")
    for s in stages:
        print(" %18s" % s, end="")
    print()
    for h in habs:
        print("  %-22s" % h, end="")
        for s in stages:
            print(" %18d" % sum(1 for r in rows if r["habitat"] == h and r["stage"] == s), end="")
        print()

    print("\nverdicts among resolved panels:")
    vt = {}
    for r in rows:
        if r["stage"] in RESOLVED:
            key = (r["habitat"], r["verdict"] or "NA_tier_unavailable")
            vt[key] = vt.get(key, 0) + 1
    for (h, v), c in sorted(vt.items()):
        print("  %-22s %-24s %d" % (h, v, c))
    return 0


if __name__ == "__main__":
    sys.exit(main())
