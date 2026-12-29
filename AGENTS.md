# bloodworks

Personal software factory monorepo where all software is written in the [Blood](https://github.com/anomalyco/blood) programming language.

## Blood version & language reference

- **Pinned toolchain:** Blood `v0.0.28` (defined in `nix/blood.nix`).
- **Required reading before writing `.blood` code:** read `.agents/skills/blood/SKILL.md` (and `.agents/skills/blood/references/*.md` when hitting syntax, ownership, or error diagnostics). Blood is pre-alpha; never guess syntax or stdlib APIs from memory.

## Repository layout

```text
workspace.blood          Root Blood workspace (`members: ["pkg/*", "apps/*"]`)
package.lock             Shared workspace lockfile
blood-lint.json          Workspace lint rules (`{"lexicon": true}`)
flake.nix                Auto-discovers `apps/*` and exposes packages, scripts, devShell
nix/
  blood.nix              Pinned Blood toolchain derivation
  discoverApps.nix       Auto-discovers apps from `apps/*/package.blood`
  mkBloodApp.nix         Builds & caches runnable Nix packages for each app
  shell.nix              Dev shell (`blood`, `clang`, `nixd`)
  scripts/               `lint`, `test`, `build`, `benchmark`, `clean`
apps/<name>/             Standalone software (each has `package.blood`, `README.md`, `src/`)
pkg/<name>/              Shared internal Blood libraries (extract only on 2nd use)
.agents/skills/blood/    Symlinked by `nix/shell.nix` to the pinned Blood toolchain's bundled skill
```

## Architecture & coding conventions

Follow the patterns established in `apps/dev/`:

- **Boundary DI via Blood services:** define narrow `service` interfaces for side effects (`Discovery`, `Picker`, `Terminal`, etc.) and keep core domain logic and state transitions pure.
- **Explicit capabilities:** declare the minimum `caps` and `ffi` needed in `apps/<name>/package.blood`. Transitive dependency `grants` are approved only at the root `workspace.blood`. Avoid `allow_ffi: true` unless genuinely required.
- **CLI entrypoints:** prefer `@derive(cli.Command)` for command-line parsing.
- **Colocated tests & benchmarks:** place `foo_tests.blood` and `foo_bench.blood` beside `foo.blood`.
  - Test filesystem/I/O code hermetically with `provide { std.sys.MemFs }` and fake services.
  - Add native `std.Tape` property tests for parsers, ranking/filtering, and invariants.
  - Test TUIs headlessly with `tui.TestApp` when using `pkg/tui`.
- **Zero-warning lints:** code must pass `blood check` and `blood lint` (with `{"lexicon": true}`) with zero warnings or advices.
- **Shared libraries (`pkg/`):** keep code inside `apps/<name>/` until a second app needs it, then promote it to `pkg/<lib>/`.

## Commands & verification gate

Remember: **Nix flakes only see git-tracked files** — run `git add` on new files before running `nix` commands.

- **Inner loop:** `nix run .#test` (or `blood test` inside `nix develop`, optionally scoped to a filter).
- **Finish gate (run before considering any change done):**
  1. `nix run .#lint` (or `nix run .#lint -- <app>` while iterating, then full workspace at the end)
  2. `nix run .#test`
  3. `nix run .#build` (or `nix run .#build -- <app>`)
  4. `nix flake check` (when touching `flake.nix` or `nix/**`)

## Adding a new app

1. Create `apps/<name>/package.blood` with `name: "<name>"`, `version: "0.1.0" // x-release-please-version`, `src: "src"`, and `entry: "<name>.main"`.
2. Add `apps/<name>/src/main.blood` (annotate any `VERSION` constant with `// x-release-please-version`), colocated `*_tests.blood`, and `apps/<name>/README.md`.
3. Register `apps/<name>` in `release-please-config.json` (with `component: "<name>"` and `extra-files`) and `.release-please-manifest.json`.
4. Stage the new files with `git add` — `workspace.blood` and `flake.nix` auto-discover `apps/*` automatically (no edits to `flake.nix` needed).
5. Add an entry to the apps table in the root `README.md`.
6. Run the finish gate (`lint`, `test`, `build`, `nix run .#<name> -- --help` / `--version`).

## Commits & releases

Releases are automated per-app via `release-please` (`.github/workflows/release.yml`, `release-please-config.json`, `.release-please-manifest.json`). **Commit subjects become the public release notes in `apps/<name>/CHANGELOG.md`**, so structure commits accordingly:

- **Write user-facing Conventional Commits:** use `feat(<app>):`, `fix(<app>):`, or `feat!(<app>):` with clear, user-facing subjects. Never leave noisy follow-up commits like `fix: address review findings` in a PR — squash fixups into the commit they belong to.
- **Keep commits path-scoped:** `release-please` assigns a commit to an app's changelog based on **which files it touches**, not just its scope label:
  - Commit `pkg/*` changes separately from `apps/*` so internal library work does not leak into app changelogs.
  - Commit changes to different `apps/<name>/` directories separately so each app gets its own accurate changelog entry.
- **Only `apps/*` are versioned:** `pkg/*` libraries are internal and ship statically inside whichever apps release next.
- **Merge strategy for multi-app PRs:** use **Rebase and merge** (or a merge commit) rather than squashing across `pkg/*` and multiple `apps/*` so `release-please` attributes each commit to the right app.
- `release-please` opens a single combined Release PR for all changed apps, updating each app's `CHANGELOG.md`, `package.blood`, and any `// x-release-please-version`-annotated source files.
- Merging the Release PR creates per-app `<app>/v<version>` tags and GitHub Releases, and triggers the `publish` matrix job to build and upload each app's Linux release tarball + `.sha256`.

## Upgrading Blood

1. Update `version`, platform SHA-256 hashes, and `bloodSrc` (`rev` + `hash`) in `nix/blood.nix`, and update the pinned version note above.
2. Run `blood pkg update` to refresh `package.lock`, then fix any breaking changes across `pkg/*` and `apps/*` (`nix develop` / `direnv` automatically updates `.agents/skills/blood` to the new toolchain's bundled skill).
3. Verify with `nix run .#lint`, `nix run .#test`, `nix run .#build`, `nix build .#default`, and `nix flake check`.
