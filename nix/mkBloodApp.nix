{
  lib,
  stdenv,
  blood,
  clang,
  git,
  name,
  version ? "0.1.0",
  entry,
  appDir,
  allApps ? { },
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
      (lib.fileset.fileFilter (file: file.name == "package.blood") (workspaceRoot + "/apps"))
      (lib.fileset.fileFilter isBuildSource appDir)
    ];
  };

  otherApps = lib.filter (app: app.name != name) (lib.attrValues allApps);

  stubOtherApps = lib.concatMapStringsSep "\n" (app: ''
    other_src="apps/${app.dir}/${app.srcDir}"
    mkdir -p "$other_src"
    if [ -z "$(find "$other_src" -name '*.blood' -print -quit)" ]; then
      printf 'namespace %s\n' "${app.name}" > "$other_src/_stub.blood"
    fi
  '') otherApps;
in
stdenv.mkDerivation {
  pname = name;
  inherit version;

  inherit src;

  nativeBuildInputs = [
    blood
    clang
    git
  ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR/home"
    export XDG_CACHE_HOME="$TMPDIR/home/.cache"
    export BLOOD_CC="${clang}/bin/clang"
    export BLOOD_STD_STORE="${blood}/libexec/blood/std-store"

    # Seed Blood's offline git mirror for anomalyco/blood so `blood pkg fetch --offline`
    # works cleanly inside the pure Nix build sandbox without network access.
    mirror="$XDG_CACHE_HOME/blood/v1/pkgs/git/${blood.mirrorId}.git"
    mkdir -p "$(dirname "$mirror")"
    cp -r "${blood.pkgMirror}" "$mirror"
    chmod -R u+w "$mirror"

    ${stubOtherApps}

    blood pkg fetch --offline
    blood build "${entry}" --release -o "${name}"

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 "${name}" "$out/bin/${name}"

    runHook postInstall
  '';

  meta = {
    mainProgram = name;
    platforms = blood.meta.platforms;
  };
}
