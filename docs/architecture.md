# Architecture & CLI Conventions

Patterns shared across `bloodworks` apps (`clot`, `dev`, `llm`, `run`, `sap`).

## Core architecture

- **Boundary DI via Blood services:** isolate side effects behind narrow `service` interfaces (`Scanner`, `Signaler`, `Discovery`, `Picker`, `Git`, `GitHub`, etc.) and keep parsers, formatters, ranking, and orchestration pure.
- **Wire `*.Live` only in `main()`:** `execute(...)` / `cmd_*(...)` functions declare `needs { ... }` so tests can swap in fake layers and `std.sys.MemFs` without touching production code.
- **Prefer zero external runtime dependencies:** read OS interfaces directly (e.g. `/proc` in `clot`, pure-FS discovery in `run`) when practical instead of shelling out to `jq`/`lsof`/`fuser`.

## Shared libraries (`pkg/`)

Promote code from `apps/<name>/` to `pkg/<lib>/` **only on its 2nd use**. Current shared packages:

- `pkg/picker` — interactive fuzzy TUI picker (renders to `/dev/tty` so `stdout` stays clean for `-p`).
- `pkg/process` — `CommandSpec`, `run_capture`, `run_capture_raw`, `run_interactive`, `run_stderr_only`.
- `pkg/git` — narrow shared git primitives (`common_dir`, `current_branch`, `default_branch`, `is_clean`).

## CLI UX conventions

- **Parsing:** use `@derive(cli.Command)` with an options struct when a function takes 2+ boolean flags.
- **Standard flags:**
  - `-v, --version` — print `VERSION` (`// x-release-please-version`) and exit `0`.
  - `-p` — print the machine-readable result (`path`, `command`, `pid`, drafted commit message) to `stdout` without side effects.
  - `-l, --list` — print non-interactive list output (exit `0` with empty output when nothing is found).
- **Streams:** machine-readable output goes to `stdout`; progress notes, spinners (gated on `is_tty(2)`), and errors go to `stderr`.
- **Shell integration (`bash`):**
  - Use `if target="$(command <app> ...)"; then ... else return $?; fi` so `set -e` shells don't exit on cancel.
  - Prefix `cd` with `CDPATH= cd -- "$target"` so relative paths and leading `-` are safe.
  - Check `[ -n "$target" ] && [ -d "$target" ]` before `cd` (never jump to `$HOME` on empty output).

## Dependency & capability hygiene

- Declare the minimum `caps` on each `Dep` in `apps/<name>/package.blood`.
- Approve transitive dependency `grants` only at the root `workspace.blood`.
- Avoid `allow_ffi: true` unless genuinely required (e.g. `terminal`/`tui`).
- Keep test-only packages (like `verify`) in `test_deps` via `blood pkg add <name> --test`.
