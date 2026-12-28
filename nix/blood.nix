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
  version = "0.0.22";
  rev = "0d07ddcf89721ce27cff19f8a346029fc0f28937";

  # Exact commit metadata for `rev` (from `git cat-file -p <rev>`), used to
  # reconstruct the exact commit SHA offline from the deterministic tarball
  # without using non-deterministic `fetchgit { leaveDotGit = true; }`.
  commitParent = "2619ae2953e07b02dc79ca904986713dc3186031";
  commitAuthor = "Kit Langton <kit.langton@gmail.com> 1798088573 +0000";
  commitMessage = "release: prepare v0.0.22";

  bloodSrc = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    inherit rev;
    hash = "sha256-cKTClYp7lGg7g7yUDybvZFtJP488VRgGp9hx7z3NXhI=";
  };

  pkgMirror =
    runCommand "blood-${version}-pkg-mirror.git"
      {
        nativeBuildInputs = [ git ];
      }
      ''
        cp -r "${bloodSrc}" "$TMPDIR/src"
        chmod -R u+w "$TMPDIR/src"
        cd "$TMPDIR/src"
        git init -q
        git add -A
        tree="$(git write-tree)"
        commit="$(git hash-object -t commit -w --stdin <<EOF
tree $tree
parent ${commitParent}
author ${commitAuthor}
committer ${commitAuthor}

${commitMessage}
EOF
)"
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
      sha256 = "f2189452575967f00d754e8a9c67dc6a915f9d8e8110b65514dcf52547e20b7b";
    };
    aarch64-linux = {
      host = "linux-arm64";
      sha256 = "2a40114ff137097ea3910351f8859762712af567d5d4387ccf92ed15071da468";
    };
    aarch64-darwin = {
      host = "macos-arm64";
      sha256 = "c25990eff1787df0a1be04a66173f5f46c32d0c9c90766ec3b28a70d6f17d5c4";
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
