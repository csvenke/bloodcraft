# Testing Playbook

Tests in `bloodworks` exist to **catch real bugs and survive refactors** — with as little test code as possible.

## Core rules

- **Test observable behavior, never implementation details:** assert on inputs, outputs, and boundary effects. A refactor that preserves behavior should not break tests.
- **Mock only external boundaries:** keep tests 100% hermetic and offline using `provide { std.sys.MemFs }` and fake Blood `service` layers (`Process`, `Git`, `Picker`, `Signaler`, etc.). Never mock internal helpers.
- **Keep tests readable and consolidated:** place `foo_tests.blood` beside `foo.blood`. Group related edge cases into one clearly named test (e.g. `"parse_port rejects malformed inputs"`) rather than many 3-line tests. Name tests after the behavior, not the implementation.

## Choose the right test type

| Use `pkg/verify` (`verify.simulate_with` + `ReachTracker`) | Use plain unit tests |
| --- | --- |
| Parsers, decoders, encoders, quoting/escaping | Concrete malformed inputs & boundary literals (`""`, `":"`, `null`, lowercase hex, control bytes) |
| Ranking, filtering, sorting, deduplication | CLI flag parsing (`cli.parse_spec`) and `format_error` strings |
| Stateful domain / TUI state machines (`pkg/picker`) | Orchestration & error paths (`EPERM`, `ESRCH`, cancel, partial failures) via fake services |
| Anywhere 1 oracle replaces 5+ repetitive happy-path tests | Headless TUI visual checks (`tui.TestApp`: layout modes, counters, escape sanitization) |

## Writing high-signal `pkg/verify` specs

- **Test-only dep:** add via `blood pkg add verify --test` (`test_deps` only; zero impact on release binaries). Do not add `verify` to apps with no parsers or state machines (e.g. `apps/dev`).
- **Use a real oracle, not weak sanity checks:** compare against an independent reference (full struct equality, exact set difference, score ordering), not just `out.len() <= in.len()`.
- **Separate invariants from reachability:** fail immediately with `verify.Check.fail(...)` whenever an invariant breaks; use `ReachTracker` (`rt.expect(.Sometimes, ...)`) *only* to prove the generator actually exercised edge-case branches (preventing vacuous passes).
- **Fixed seeds, ~200 trials:** keeps CI deterministic and fast while exploring 25× more cases than raw 8-seed `std.Tape` tests.
- **Advanced checks when warranted:** use `verify.compare` for differential testing against a naive reference, and `verify.breaks` for mutation checks on tricky algorithms.

## What NOT to test

- Trivial constructors, getters, or compiler-guaranteed derives (`@derive(Eq)`).
- Duplicate happy-path examples already strictly covered by a `pkg/verify` oracle.
- Live network, real git remotes, or host filesystem state inside `blood test` (verify `.Live` layers with targeted smoke tests instead).
