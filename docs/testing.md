# Testing Playbook

**Easy to test is our #1 design priority.** If the business logic is easy to write clean, high-signal tests for, the architecture is healthy.

Tests in `bloodcraft` exist to **catch real bugs and survive refactors** — with as little test code as possible.

Reference implementation: [`apps/dev/src/`](../apps/dev/src/).

## Test Pain = Architecture Smell

When writing a test feels awkward or noisy, treat it as design feedback — fix the boundary instead of muscling through in the test:

| Test smell | What it means | Fix |
| --- | --- | --- |
| Need 4–5 unrelated fake layers to test 1 CLI flag | Controller conflates parsing/routing with execution | Separate pure `parse_cli_command` and focused per-command handlers with narrow `needs` |
| Need `Shared<Mutex<...>>` + `defer release_mutex` inside test bodies | Either a pure decision is trapped in an effect, or fakes lack a Spy service | Extract a pure function (no `needs`), or use a **Port + Spy layer** (`layer Port.Fake: Port, PortSpy`) |
| Had to write a glue helper in `*_tests.blood` to stitch two production functions together | Production boundary is split in the wrong place | Align the port/use-case boundary with the real user behavior |
| Need `EnvMap` setup to test simple fallback logic | Env reading is tangled into pure parsing/selection logic | Pass `Option<str>` into a pure helper (`parse_default_roots`, `select_editor`) |
| Multiple ad-hoc fakes for the same port (`TestGit`, `CommitTestGit`, `RejectingGit`) | Adding one port method breaks every test file | Consolidate into one configurable `Port.Fake(PortFakeConfig { ... })` with defaulted fields in `src/fakes/<port>_fake_tests.blood` |

## Core rules

- **Test observable behavior, never implementation details:** assert on inputs, outputs, and boundary effects. A refactor that preserves behavior should not break tests.
- **Mock only external boundaries:** keep tests 100% hermetic and offline using Blood's built-in test layers and fake port `layer`s. Never mock internal helpers.
- **Colocated, consolidated, Newspaper-ordered:** place `foo_tests.blood` beside `foo.blood`. Put `test "..."` blocks at the top and fake layers/helpers at the bottom. Group related cases into one clearly named test (e.g. `"parse_default_roots prefers DEV_PATHS then HOME then empty"`) rather than many 3-line tests.

## Testing strategy by architectural ring

| Ring | How to test | Layers needed |
| --- | --- | --- |
| `domain/` & pure adapter helpers | Direct input → output assertions (`parse_cli_command`, `format_error`, `split_editor_command`, `check_exit_status`) | **None** (zero `provide`) |
| `use_cases/` | Behavioral tests through the use-case function using parameterized stubs and Port + Spy layers | Fake domain port layers only |
| Driven `adapters/` | Hermetic adapter tests against Blood's deterministic test layers | `std.sys.MemFs`, `std.tasks.Tasks.Deterministic`, `std.sys.Env.Fixed`, `std.sys.Clock.Fixed` |
| Driving `adapters/cli.blood` | Pure arg-to-command parsing + stdio capture tests | `std.sys.Stdio.Capture` (never hand-roll `CaptureStdio`) |

## Idiomatic Blood test-fake patterns

### 1. Parameterized & configurable fake layers

Use constructor parameters (`move`) — or a defaulted `*FakeConfig` struct for larger ports — instead of duplicating one-off fake layers (`EmptyFinder`, `DemoFinder`, `FailingFinder`, `CommitTestGit`):

```blood
pub layer Settings.Fixed(move roots: Vec<str>): Settings {
    fn default_search_roots() -> Vec<str> {
        roots.clone()
    }
}

pub struct GitFakeConfig {
    pub toplevel: str = "/repos/plain",
    pub head: str = "aaaa2222",
    pub changed: Vec<str> = [],
    pub reject_add_intent: bool = false,
}

pub layer Git.Fake(move cfg: GitFakeConfig): Git {
    fn toplevel(_cwd: str) -> str fails { Error } { cfg.toplevel.clone() }
    // ...
}
```

When a fake is reused across multiple test files (e.g. `use_cases_tests.blood` and `cli_tests.blood`), place it in its own `src/fakes/<port>_fake_tests.blood` file (using the `*_tests.blood` suffix so Blood excludes it from release binaries and `unwired_export` lints). Keep single-file fakes `priv layer` at the bottom of their `*_tests.blood`.

### 2. Stateful Port + Spy layers (zero mutex noise in tests)

Follow the same pattern as Blood's `std.sys.Stdio.Capture` + `std.sys.Stdio.CaptureControl`: a single `layer` implements both the port and a spy service, holding `let state: Shared<Mutex<...>>`. Each `provide` creates fresh isolated state and releases it automatically on exit:

```blood
priv service EditorSpy {
    fn calls() -> EditorCalls
}

pub layer WorkspaceEditor.Fake: WorkspaceEditor, EditorSpy {
    let state: Shared<Mutex<EditorCalls>> = Shared.new_mutex(EditorCalls {})
    fn rename_tab(project_name: str) {
        Shared.with_mutex(state) { mut rec => rec.renamed_to = .Some(project_name.clone()) }
    }
    fn open_editor(project_path: str) fails { Error } {
        Shared.with_mutex(state) { mut rec => rec.opened_path = .Some(project_path.clone()) }
    }
    fn calls() -> EditorCalls {
        Shared.with_mutex(state) { rec => rec.clone() }
    }
}
```

> **Visibility & forwarding note:** in Blood, `priv layer Service.Impl` is a file-private companion. Keep single-file test fakes `priv layer`; mark shared test fakes `pub layer` inside `*_tests.blood` (test batches are excluded from release binaries and `blood lint`'s `unwired_export`/`lexicon` checks). Forwarding middleware layers using `..` can only target one service, so pass a `Shared<Mutex<...>>` counter when spying on a `..` wrapper.

### 3. Prefer deterministic stdlib layers

- Use `std.sys.Stdio.Capture` (+ `stdout_text()`, `stderr_text()`, `clear_stdout()`) instead of hand-rolling stdio capture layers.
- Use `std.tasks.Tasks.Deterministic` instead of `std.tasks.PoolTasks` in unit tests so parallel maps run deterministically without spawning OS thread pools.
- Use `std.sys.MemFs` and `std.sys.Env.Fixed` / `std.sys.Env.Empty` for filesystem and environment adapters.

## Choose the right test type

| Use `pkg/verify` (`verify.simulate_with` + `ReachTracker`) | Use plain unit tests |
| --- | --- |
| Parsers, decoders, encoders, quoting/escaping | Concrete malformed inputs & boundary literals (`""`, `":"`, `null`, lowercase hex, control bytes) |
| Ranking, filtering, sorting, deduplication | CLI flag parsing (`parse_cli_command`) and `format_error` strings |
| Stateful domain / TUI state machines (`pkg/picker`) | Orchestration & error paths (`EPERM`, `ESRCH`, cancel, partial failures) via fake services |
| Anywhere 1 oracle replaces 5+ repetitive happy-path tests | Headless TUI visual checks (`tui.TestApp`: layout modes, counters, escape sanitization) |

## Writing high-signal `pkg/verify` specs

- **Test-only dep:** add via `blood pkg add verify --test` (`test_deps` only; zero impact on release binaries). Do not add `verify` to apps with no complex parsers or state machines (e.g. `apps/dev`).
- **Use a real oracle, not weak sanity checks:** compare against an independent reference (full struct equality, exact set difference, score ordering), not just `out.len() <= in.len()`.
- **Separate invariants from reachability:** fail immediately with `verify.Check.fail(...)` whenever an invariant breaks; use `ReachTracker` (`rt.expect(.Sometimes, ...)`) *only* to prove the generator actually exercised edge-case branches (preventing vacuous passes).
- **Fixed seeds, ~200 trials:** keeps CI deterministic and fast while exploring 25× more cases than raw 8-seed `std.Tape` tests.
- **Advanced checks when warranted:** use `verify.compare` for differential testing against a naive reference, and `verify.breaks` for mutation checks on tricky algorithms.

## What NOT to test

- Trivial constructors, getters, or compiler-guaranteed derives (`@derive(Eq)`).
- Duplicate happy-path examples already strictly covered by a `pkg/verify` oracle.
- Live network, real git remotes, or host filesystem state inside `blood test` (verify `.Live` layers with targeted smoke tests instead).
