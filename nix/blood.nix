{
  lib,
  stdenv,
  fetchurl,
  fetchFromGitHub,
  runCommand,
  makeWrapper,
  patchelf,
  clang,
  git,
}:

let
  version = "0.0.30";
  rev = "c28f09053cb2fdabfd3bd6ee6aa8222ad3614309";

  # Exact commit metadata after `tree <sha>\n` for `rev` (from `git cat-file -p <rev>`),
  # used to reconstruct the exact commit SHA offline from the deterministic tarball
  # without using non-deterministic `fetchgit { leaveDotGit = true; }`.
  commitRest = ''
    parent 9385276f68e81e10e12415c2f7a9d9dfc566c24f
    author Kit Langton <7587245+kitlangton@users.noreply.github.com> 1798755739 +0000
    committer Kit Langton <7587245+kitlangton@users.noreply.github.com> 1798756139 +0000

    docs(release): refine v0.0.30 upgrade and migration notes

    Add BLOOD_TOOLCHAIN=local blood pkg update (and package.lock commit
    note) to releases/pending/v0.0.30.upgrade.md, and name BG_ERR_LIMIT with
    general exclude-pattern wording in the v0.0.30 notes and migration file.
  '';

  bloodSrc = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    inherit rev;
    hash = "sha256-mNEDNGkjpdnr6GSf2+1aE/WUVuHYuYtnAm8KtZ4uTrk=";
  };

  pkgMirror =
    runCommand "blood-${version}-pkg-mirror.git"
      {
        nativeBuildInputs = [ git ];
        passAsFile = [ "commitRest" ];
        inherit commitRest;
      }
      ''
        cp -r "${bloodSrc}" "$TMPDIR/src"
        chmod -R u+w "$TMPDIR/src"
        cd "$TMPDIR/src"
        git init -q
        git add -A
        tree="$(git write-tree)"
        commit="$({ printf 'tree %s\n' "$tree"; cat "$commitRestPath"; } | git hash-object -t commit -w --stdin)"
        test "$commit" = "${rev}"
        git update-ref "refs/tags/v${version}" "$commit"
        git update-ref HEAD "$commit"
        git clone --bare -q "$TMPDIR/src" "$out"
        git -C "$out" update-ref "refs/tags/v${version}" "$commit"
        git -C "$out" update-ref HEAD "$commit"
      '';

  sources = {
    x86_64-linux = {
      host = "linux-x86_64";
      sha256 = "634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab";
    };
    aarch64-linux = {
      host = "linux-arm64";
      sha256 = "db755c912a1de54152ba1cb7bebcc0cf7266356416df4f29e650df3bae96a387";
    };
    aarch64-darwin = {
      host = "macos-arm64";
      sha256 = "302e8fa1c7cdf15822870f8c4577eb7fd1f4796f06beedba6f545f2ac55007ed";
    };
  };

  source =
    sources.${stdenv.hostPlatform.system}
      or (throw "Unsupported system for blood: ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "blood";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-${source.host}.tar.gz";
    inherit (source) sha256;
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    patchelf
    clang
  ];

  # We patch the ELF interpreter explicitly on Linux and rebuild std-store
  # against the patched binary so Blood runs inside pure Nix build sandboxes
  # (and on NixOS without nix-ld). Leave post-install fixup disabled so
  # std-store's /proc/self/exe digest matches the installed binary.
  dontConfigure = true;
  dontPatchELF = true;
  dontStrip = true;

  buildPhase = ''
    runHook preBuild

    ${lib.optionalString stdenv.hostPlatform.isLinux ''
      blood_bin="$PWD/blood"
      chmod 0755 "$blood_bin"
      patchelf --set-interpreter "$(cat "${stdenv.cc}/nix-support/dynamic-linker")" "$blood_bin"

      export HOME="$TMPDIR/home"
      export XDG_CACHE_HOME="$TMPDIR/home/.cache"
      export BLOOD_CC="${clang}/bin/clang"
      mkdir -p "$HOME" "$TMPDIR/std-store-rebuilt"

      cp -r "${bloodSrc}" "$TMPDIR/blood-src"
      chmod -R u+w "$TMPDIR/blood-src"
      (
        cd "$TMPDIR/blood-src"
        "$blood_bin" build --std-store "$TMPDIR/std-store-rebuilt"
      )
      rm -rf std-store
      mv "$TMPDIR/std-store-rebuilt" std-store
    ''}

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/libexec/blood" "$out/bin"
    install -m 0755 blood "$out/libexec/blood/blood"
    cp -r std-store "$out/libexec/blood/std-store"
    cp -r share "$out/libexec/blood/share"

    # Default BLOOD_CC to Nix's wrapped clang (16+ required by Blood) and
    # BLOOD_STD_STORE to the bundled std-store so the toolchain is self-contained.
    makeWrapper "$out/libexec/blood/blood" "$out/bin/blood" \
      --set-default BLOOD_STD_STORE "$out/libexec/blood/std-store" \
      --set-default BLOOD_CC "${clang}/bin/clang"

    runHook postInstall
  '';

  passthru = {
    inherit pkgMirror;
    mirrorId = "a948e0a4bcb56f2d5d34c30dcbf9486f04fd9b066d1fc6bfe72ab50f6a1551a6";
  };

  meta = {
    description = "The Blood programming language compiler and toolchain";
    homepage = "https://blood-lang.org";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames sources;
    mainProgram = "blood";
  };
}
