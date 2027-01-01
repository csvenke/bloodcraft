# ops

Deterministic, harness-agnostic CLI + bundled Agent Skill for running autonomous, gate-tested, adversarially reviewed coding missions across any AI coding harness (OpenCode, Pi, Claude Code, Codex, etc.).

## Install

```bash
nix profile add github:csvenke/bloodcraft#ops
```

`sap` is optional: when `sap` is installed and the repository is a `sap` bare-repo container, `ops init` isolates missions in a new `sap` worktree; otherwise `ops` runs in-place on the current checkout.

## Quick Start

```bash
# Install the embedded SKILL.md into ~/.agents/skills/ops/SKILL.md
ops setup

# Or install into the current project (.agents/skills/ops/SKILL.md)
ops setup --local

# Preview without writing
ops setup --dry-run
```

All any AI coding harness needs is `ops` on `PATH` and its installed `SKILL.md`. After `ops setup`, normal `ops` commands automatically keep unmodified `SKILL.md` files in sync when the binary is upgraded (symlinks and locally edited files are never overwritten; set `OPS_NO_AUTO_SYNC=1` to disable).

## Core Workflow

| Command | Purpose |
| --- | --- |
| `ops skill` / `ops setup` | Print or install the canonical embedded `SKILL.md` |
| `ops recall --repo --json` | Recall repo/global lessons, proven gate timings, and rework hotspots |
| `ops init --spec <file\|-> --json` | Validate JSON manifest, isolate in a `sap` worktree when appropriate, create mission state |
| `ops status --json` | Single source of truth after context compaction (phase, next task, budgets, guardrails) |
| `ops gate baseline\|run\|final --json` | Run verification gates with process-group timeouts and baseline diffing |
| `ops tree-hash --save\|--verify <label>` | Verify read-only reviewers did not mutate the working tree (Blake3 digest) |
| `ops brief <N\|final> --reviewer` | Emit deterministic review packet (task diff vs `HEAD` or full `base..HEAD` diff) with read-only review contract and fresh repo lessons |
| `ops task <N\|final> verify\|park\|rework` | Record verdicts, auto-commit checkpoints on `verify`, stash unfinished edits on `park`, and enforce the 1-rework budget |
| `ops abort [--reason <text>]` | Cancel mission and snapshot state without touching the working tree |
| `ops close --status completed\|stopped` | Verify final gates, commit any final rework, render ground-truth `debrief.md`, and update repo gate/hotspot telemetry |
| `ops learn --kind ... --summary ...` | Record curated repo or global lessons (`gotcha`, `review_pattern`, `decision`, `convention`) anchored to `HEAD` |
| `ops memory list\|confirm\|forget <id>` | List stored lessons with freshness status, confirm a re-verified lesson at `HEAD`, or mark a lesson forgotten |
| `ops list` / `ops show` / `ops logs` | Inspect past missions and captured gate logs (with interactive fuzzy picker) |

## State & Memory Layout

Stored under `${XDG_STATE_HOME:-~/.local/state}/ops/`:

```text
missions/<YYYY-MM-DD>-<slug>[-N]/
  state.json    Canonical mission state
  plan.md       Verbatim approved plan
  logs/*.log    Captured stdout/stderr for every gate run
  debrief.md    Ground-truth final report
memory/
  global.json                Cross-repo workflow lessons
  repos/<slug>-<hash>.json   Repo gate telemetry, rework hotspots, and lessons
```
