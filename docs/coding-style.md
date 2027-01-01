# Coding Style Playbook

How we write `.blood` files and functions across `bloodworks`: Clean Code principles adapted to idiomatic Blood.

Reference implementation: [`apps/dev/src/`](../apps/dev/src/).

## 1. Newspaper Article Ordering (Stepdown Rule)

Optimize every file for a human scanning top-to-bottom. Blood resolves definitions across the whole package with no forward declarations, so **always put the headline first and the details below**:

1. `namespace <app>`
2. File-private constants used by the headline (e.g. `VERSION`, `DIR_ICON`, `MAX_WALK_DEPTH`)
3. **Public headline** — the primary `pub fn`, `pub service`, `pub layer *.Live`, or domain types
4. **Mid-level workflow steps** — the helpers called directly by the headline, in rough call order
5. **Low-level mechanics** — byte scanners, predicates, spec builders, small private structs

In `*_tests.blood` files, apply the same rule: put the `test "..."` blocks at the top and test helpers / fake layers at the bottom.

## 2. Small Functions, Single Level of Abstraction

- **Each function does one coherent thing** at one level of abstraction.
- A high-level workflow (`switch_project`, `find_git_projects`, `run_cli`) should read like an outline of steps — never mix orchestration with byte-level quote parsing or exit-code decoding.
- **Avoid over-fragmentation:** do not shatter a clear 10-line function into five 2-line wrappers that force readers to jump around. Split when a block represents a distinct concept, removes nesting, or extracts a pure decision that can be unit-tested directly.
- **Use defaulted `*Options` structs for multi-option use cases:** when a use case takes multiple optional flags (e.g. `worktree`, `note`, `findings`), group them into a `pub struct <Action>Options` with field defaults (`= .None`, `= false`, `= []`). Adding a new optional flag won't cause shotgun surgery across existing callers and tests.

## 3. "Boring", Immediately Obvious Naming

Pick names that state *exactly* what something does on first read — never clever, vague, or abbreviated.

- **Use specific verbs and nouns:**
  - `switch_project` instead of `run`
  - `list_immediate_subdirectories` instead of `expand_paths`
  - `split_whitespace_fields` instead of `split_fields`
  - `run_command_best_effort` instead of `run_quiet`
- **Avoid junk-drawer filenames:** never create `helpers.blood`, `utils.blood`, or `misc.blood`. Name files after the domain concept or user capability they own (and place tiny port-query helpers beside their `service` in `ports/`).
- **Prefer positive booleans:** `update_tab_title: bool` instead of `no_update_title: bool` (eliminates `!no_update_title` double negatives in core code; translate CLI flags like `--no-update-title` at the CLI adapter edge).
- **Follow the Blood Lexicon (`{"lexicon": true}` in `blood-lint.json`):**
  - Never repeat the package namespace in `pub` type names (`Action`/`Outcome` in `namespace clot`, not `ClotAction`/`ClotOutcome` — enforced by `lex_stutter_type`).
  - Spell out `Error`, `Options`, `Config`, `Context` (never `Err`, `Opts`, `Cfg`, `Ctx`).
  - Name services after their role noun (`Settings`, `ProjectFinder`, `WorkspaceEditor` — never `*Service`, `*Provider`, `*Backend`).
  - Name layers `Service.Impl` (`Settings.Live`, `ProjectFinder.Live`, `WorkspaceEditor.Fake`).
  - Predicates start with `is_*`, `has_*`, or `contains`.
  - Conversions use `as_*` (borrow), `to_*` (owned copy), `into_*` (consuming), `from_*` (construct/validate).

## 4. Make Illegal States Unrepresentable

Replace boolean flag structs, mystery boolean parameters, and magic sentinel return values with tagged `enum`s:

```blood
// Avoid: boolean flags allow meaningless combinations, `scan(false)` is opaque at call sites,
// and returning "" to mean "print nothing" hides intent.
pub struct Options { pub print_path: bool, pub no_update_title: bool }

// Prefer: every state is valid and self-documenting at every call site.
@derive(Copy, Eq, Show)
pub enum ScanScope {
    CurrentUser,
    AllUsers,
}

@derive(Copy, Eq, Show)
pub enum SwitchAction {
    PrintPath,
    OpenEditor { update_tab_title: bool },
}
```

## 5. Functional Core, Imperative Shell

Push side effects to the thinnest possible outer shell and keep decisions pure (no `needs`):

```blood
// Thin effectful shell:
priv fn resolve_editor_from_env() -> str needs { std.sys.Env } fails { Error } {
    select_editor(std.sys.Env.var_non_empty("VISUAL"), std.sys.Env.var_non_empty("EDITOR"))?
}

// Pure decision (tested with zero `provide` and zero fakes):
priv fn select_editor(visual: Option<str>, editor: Option<str>) -> str fails { Error } { ... }
```

Pure functions are easier to read, impossible to break with environment pollution, and effortless to test.

## 6. Blood Visibility & Lint Hygiene

- Mark cross-layer domain types, ports, use cases, and `*.Live` layers `pub`.
- Mark file-internal helpers as **free `priv fn`** (not `pub fn` and not `priv fn Type.method`):
  - Avoids `unwired_export` lint warnings in binary packages.
  - Sibling `*_tests.blood` files in the same package and `namespace` can call free `priv fn` directly by short name.
- Always pass `blood check` and `blood lint` with **zero warnings or advices**.

## 7. Comments Explain *Why*, Not *What*

Boring names and small functions explain *what* the code does. Reserve `//` comments for non-obvious invariants, OS quirks, or tradeoffs (e.g. why child processes receive `project_path` via `--cwd` instead of process-wide `chdir`). Use `///` doc comments on public use cases and ports.
