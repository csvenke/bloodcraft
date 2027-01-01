# Architecture & CLI Conventions

Every app in `bloodworks` follows **Hexagonal Architecture (Ports & Adapters)** with Clean Architecture's **inward-only Dependency Rule**, enforced at compile time by Blood's `needs { ... }` effect rows.

Reference implementation: [`apps/dev/src/`](../apps/dev/src/).

## Project layout ("Screaming Architecture")

Opening `apps/<name>/src/` should immediately tell a developer **what the app does** (its domain and use cases) and **what it talks to** (its adapters), before reading a single line of code.

Use this standard blueprint for every app:

```text
apps/<name>/src/
  main.blood                   # Composition root ONLY (VERSION + provide *.Live -> run_cli)
  domain/                      # Pure entities, value types, domain errors, domain rules (zero `needs`)
    <entity>.blood
    error.blood
  ports/                       # Outbound service interfaces (1 file per port, domain types only)
    <port>.blood
  use_cases/                   # Application workflows (1 file per user capability + colocated tests)
    <action>.blood
    <action>_tests.blood
  adapters/                    # Flat driving (CLI) and driven (*.Live) adapters + colocated tests
    cli.blood
    cli_tests.blood
    <driver>.blood
    <driver>_tests.blood
  fakes/                       # Optional: shared configurable *.Fake layers (only when reused across test files)
    <port>_fake_tests.blood
```

- **Single package namespace:** all files under `apps/<name>/src/**` share `namespace <name>` (matching `blood guide style`: internal subfolders keep the parent namespace without a manifest). This avoids cross-file prefix noise while keeping the directory tree explicit.
- **One file per port:** each external dependency has its own file under `ports/`, making the app's boundary surface visible from a directory listing.
- **Flat `adapters/` (fold 3+ sibling drivers):** keep driving (`cli.blood`) and driven (`<tech>_<port>.blood`) adapters flat inside `adapters/` by default. Fold a family of 3 or more sibling drivers into a named subfolder (e.g. `adapters/runners/` in `apps/run`), and split `adapters/driving/` vs `adapters/driven/` only if an app grows multiple entrypoints (e.g. CLI + HTTP + TUI).

## The Dependency Rule (inward only)

Dependencies point strictly inward toward `domain/`:

```text
main.blood  -->  adapters/  -->  use_cases/  -->  ports/  -->  domain/
```

| Ring | Allowed `needs` | Owns | Never imports or leaks |
| --- | --- | --- | --- |
| `domain/` | **None** (100% pure) | Entities, value objects, domain `Error`, pure invariants | `std.sys.*`, I/O, CLI flags, UI icons/formatting |
| `ports/` | None (or own/sibling port for tiny helpers) | Narrow outbound `service` contracts in domain terms + tiny port convenience helpers | `std.sys.IoError`, `picker.Error`, OS/library types |
| `use_cases/` | **Domain ports only** | Application orchestration, fallback rules, typed domain outcomes | `std.sys.*`, third-party adapters, stdout/stderr |
| `adapters/` | `std.sys.*`, `std.tasks.*`, `pkg/*` | CLI parsing/rendering, `*.Live` layers, pure command/env/parser helpers | Business orchestration belonging to `use_cases/` |
| `main.blood` | Wires `provide { ... }` | `VERSION` (`// x-release-please-version`), `std.sys.Host` + `*.Live` wiring | Logic, formatting, arg parsing |

### Key boundary rules

- **Domain-shaped ports, never 1-to-1 OS wrappers:** do not wrap `std.sys.Env` or `std.sys.Fs` into generic `Environment` or `Filesystem` ports — Blood's `std.sys.*` services are already injectable! Use `std.sys.*` directly inside driven adapters, and define *domain-shaped* ports (`Settings`, `ProjectFinder`, `WorkspaceEditor`, `PortScanner`) for what use cases actually need.
- **Keep `use_cases/` strictly to user capabilities:** never add junk-drawer files like `use_cases/helpers.blood`. Put tiny port-query helpers (`resolve_worktree_dir`, `require_active_mission`) alongside their `service` in `ports/`, and keep pure domain helpers in `domain/`.
- **Keep adapter-internal seams inside `adapters/`:** if a driven adapter needs an internal `service` to stay hermetic in tests (e.g. `ProcFs` under Linux `/proc` in `apps/clot/src/adapters/proc_fs.blood`), keep it in `adapters/`, not `ports/`. `ports/` is strictly for outbound contracts required by `use_cases/`.
- **Structured domain outcomes, never pre-formatted CLI strings:** use cases never print to stdout/stderr or build user-facing text lines. Return a structured domain `enum` (e.g. `SwitchOutcome.PathSelected(str)` or `Outcome.Signaled(Vec<SignalAttempt>)`) and let `adapters/cli.blood` (and any shared `adapters/presentation.blood`) format and print it. Changing CLI copy should never break a use-case test.
- **Translate errors & presentation at the edge:** adapters catch `std.sys.IoError`, `picker.Error`, exit statuses, etc. and map them into the flat domain `Error`. Presentation details (like Nerd Font glyphs, ANSI colors, or CLI exit codes) stay inside adapters.
- **Wire `*.Live` only in `main.blood`:** `run_cli(...)` and use cases declare `needs { ... }` so tests swap in fake layers and built-in deterministic layers without touching production code.
- **Prefer zero external runtime dependencies:** read OS interfaces directly (e.g. `/proc` in `clot`, pure-FS discovery in `dev`/`run`) when practical instead of shelling out to `jq`/`lsof`/`fuser`.

## Shared libraries (`pkg/`)

Promote code from `apps/<name>/` to `pkg/<lib>/` **only on its 2nd use**. Current shared packages:

- `pkg/picker` — interactive fuzzy TUI picker (renders to `/dev/tty` so `stdout` stays clean for `-p`).
- `pkg/process` — `CommandSpec`, `run_capture`, `run_capture_raw`, `run_interactive`, `run_stderr_only`.
- `pkg/git` — narrow shared git primitives (`common_dir`, `current_branch`, `default_branch`, `is_clean`).

## CLI UX conventions

- **Parsing:** use `@derive(cli.Command)` inside `adapters/cli.blood` and map parsed flags into a pure `CliCommand` enum before executing any command.
- **Standard flags:**
  - `-v, --version` — print `VERSION` (defined in `src/main.blood` with `// x-release-please-version`) and exit `0`.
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
