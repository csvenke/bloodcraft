{
  lib,
  writeShellApplication,
  blood,
  clang,
  coreutils,
  git,
  name,
  entry,
  appDir,
  workspaceRoot ? ../.,
}:

let
  isBuildSource =
    file:
    file.name == "package.blood"
    || (
      file.hasExt "blood"
      && !(lib.hasSuffix "_tests.blood" file.name)
      && !(lib.hasSuffix "_bench.blood" file.name)
    );

  src = lib.fileset.toSource {
    root = workspaceRoot;
    fileset = lib.fileset.unions [
      (workspaceRoot + "/workspace.blood")
      (lib.fileset.maybeMissing (workspaceRoot + "/package.lock"))
      (lib.fileset.maybeMissing (workspaceRoot + "/blood-lint.json"))
      (lib.fileset.fileFilter isBuildSource (workspaceRoot + "/pkg"))
      (lib.fileset.fileFilter isBuildSource appDir)
    ];
  };
in
writeShellApplication {
  inherit name;
  runtimeInputs = [
    blood
    clang
    coreutils
    git
  ];
  text = ''
    cache_root="''${XDG_CACHE_HOME:-$HOME/.cache}/bloodworks/${name}"
    src_id="$(basename "${src}")"
    bin_dir="$cache_root/$src_id"
    bin="$bin_dir/${name}"

    if [ ! -x "$bin" ]; then
      mkdir -p "$bin_dir"
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT
      cp -r "${src}/." "$tmp/"
      chmod -R u+w "$tmp"
      (
        cd "$tmp"
        blood pkg fetch >&2
        blood build "${entry}" --release -o "$bin.tmp.$$" >&2
      )
      mv "$bin.tmp.$$" "$bin"
      rm -rf "$tmp"
      trap - EXIT
    fi

    exec "$bin" "$@"
  '';
}
