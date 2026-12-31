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
docs/                    Task-specific playbooks (testing, new apps, upgrading Blood)
.agents/skills/blood/    Symlinked by `nix/shell.nix` to the pinned Blood toolchain's bundled skill
```

## Playbooks

Read the relevant playbook before starting these tasks:

- **Designing an app or CLI:** [`docs/architecture.md`](docs/architecture.md)
- **Writing clean, idiomatic Blood code:** [`docs/coding-style.md`](docs/coding-style.md)
- **Writing or refactoring tests:** [`docs/testing.md`](docs/testing.md)
- **Scaffolding a new app:** [`docs/adding-an-app.md`](docs/adding-an-app.md)
- **Upgrading the Blood toolchain:** [`docs/upgrading-blood.md`](docs/upgrading-blood.md)

## Architecture & coding conventions

Follow the Hexagonal reference implementation in `apps/dev/`:

- **Standard Hexagonal blueprint:** organize `apps/<name>/src/` into `main.blood` (composition root only), `domain/` (pure types & errors, zero `needs`), `ports/` (one file per outbound `service`), `use_cases/` (workflows needing only domain ports), and `adapters/` (flat driving CLI + driven `*.Live` adapters), all in a single `namespace <name>`.
- **Clean, scannable code:** order every file top-down like a newspaper article (headline first, helpers below), keep functions small at a single level of abstraction, use boring obvious names, and prefer tagged enums over boolean flag soup (see [`docs/coding-style.md`](docs/coding-style.md)).
- **Explicit capabilities:** declare the minimum `caps` and `ffi` needed in `apps/<name>/package.blood`. Transitive dependency `grants` are approved only at the root `workspace.blood`. Avoid `allow_ffi: true` unless genuinely required.
- **CLI entrypoints:** prefer `@derive(cli.Command)` mapped into a pure `CliCommand` enum inside `adapters/cli.blood`.
- **Colocated tests & benchmarks:** place `foo_tests.blood` and `foo_bench.blood` beside `foo.blood`; treat test pain as an architecture smell (see [`docs/testing.md`](docs/testing.md)).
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
