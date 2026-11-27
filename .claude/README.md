# .claude/

Project configuration for Claude Code. Three files, each serving a rule the project already
has.

## settings.json

**Allow list.** The operations this project runs constantly — the `glm-benchmark` conda
Python, `Rscript`, NCBI E-utilities, the eHOMD FTP host, and read-only shell tools. These
recur dozens of times per session and prompting on each wastes attention that should go to the
numbers.

**Deny list.** Two kinds of entry.

- `torch`, `trust_remote_code` and GPU packages, because D10 records that the classical branch
  is taken and the runtime is pure classical. The deny entry makes a rule that currently lives
  in prose into one the harness enforces.
- `DECISIONS.md` and `FROZEN_RULES.md` edits. Both files state that only the project lead
  writes them. The agent has written to `DECISIONS.md` several times under explicit
  authorisation, and each instance is recorded in the entry itself. The deny rule makes that
  authorisation an explicit act each time rather than something that can happen by habit.

To write a decision under authorisation, the project lead approves the prompt the deny rule
raises. That is the intended friction, not an obstacle to work around.

## commands/checks.md

The four standing checks of D11 and D47, as a slash command. They apply to every reported
quantity and are easier to run than to remember.

## commands/activity.md

The D23 pre-dispatch unit check, run against an activity prompt **before** the activity
starts. This check has already caught three defects that would otherwise have consumed a full
run each: A1.4's undefined "fraction of panels", K2's unnamed statistic, and A4's undeclared
prevalence threshold.

## settings.local.json

Created empty (`{}`). Machine-specific settings go here — environment variables, local model
overrides, per-machine permission additions. **It should not be committed**, because this is
where credentials would land if any are ever needed. The sibling gLM project's copy holds an
API key, which is the pattern to avoid committing rather than to copy.

Add a `.gitignore` entry for it before the repository is initialised.
