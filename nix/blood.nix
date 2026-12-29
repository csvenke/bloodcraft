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
  version = "0.0.28";
  rev = "c3b7430d145ebedb7248e0b92a86780d14c8c211";

  # Exact commit metadata after `tree <sha>\n` for `rev` (from `git cat-file -p <rev>`),
  # used to reconstruct the exact commit SHA offline from the deterministic tarball
  # without using non-deterministic `fetchgit { leaveDotGit = true; }`.
  commitRest = ''
    parent 8b10816cc5797dbfdd6b961ffd607ac460d463a2
    author Aiden Cline <63023139+rekram1-node@users.noreply.github.com> 1798615035 +0000
    committer GitHub <noreply@github.com> 1798615035 +0000
    gpgsig -----BEGIN PGP SIGNATURE-----
     
     wsFcBAABCAAQBQJrNLABCRC1aQ7uu5UhlAAAU5sQABInLKLw3qG77Px+UEJXHnCj
     IyiPg35ruIcZS9JObLImhi8qJ27ZS11ZwJaZZb2Y7H1CERL0Ak4CZdsyqM9/Tuay
     LhC3wve5Q3cp4nTtfg/RiQZ/KPkQWk859sTEGXBoUh2Pv69vuppE6H/c0MtYecKC
     5hD7GExpzQhnczN0CPVsKplyshYqOFzROMuAaOWl4j/AQXJUp/9Y3DcwXw6y9ryT
     SOpDiJXIeje9vXRp8MaAcp/x0YQRJS1Ubg55+gHfwU+Xn7CXsJjqs2iK7pXllOaJ
     Vv9SeX0lSq5SwxeiRGfNL8xr92sXWOY9Fw+8HCa99yNnnDodArP2GOCLXe11Uqiv
     lXmlAv+s9hRBux3yM4I2An5a91OcgROdzleV8mzuUib2nOJj8F34ahofANOGKZsU
     to2ZcMGSPW5PAEagTSMUY4Xb8IKUMXm8Ha6EiOLEL65eeHOqIdDWZUT0beF6fNUJ
     5gbifOd074H3W66wF8OHJacz5zZNQ1e6Ax7vPlz5Mue/CjmPybq82hO7Zl7qMM+N
     LQPxTOFipXA0l/NfmSzFk0I3AcTvqVjCogEZgzoRIiXKzgmskq4DJxgRk2z1Gplm
     wc5fM2BPh44UmI4MgbyRdONppsdIxFghMHIyRyCvXfQCMXtN/g7abC0o/pMnQcjp
     inS1+mIfGUEbytwg8a3Q
     =m+Li
     -----END PGP SIGNATURE-----
     

    fix(mime): recognize .glb and .gltf extensions (#12498)

    ## What and why

    Add the IANA-registered `.glb` (`model/gltf-binary`) and `.gltf`
    (`model/gltf+json`) entries to `std.mime`'s sorted `ENTRIES` table (90
    to 92 entries, placed between `gif` and `gz` in strict ASCII byte
    order). Both `std.mime.from_extension` and `std.mime.from_path` delegate
    to `lookup_bytes`, so both now resolve `.glb` and `.gltf` with optional
    leading dot and ASCII case folding, with no public API changes
    (`api-diff 0/0/0`).

    Add the matching 2 `Case` rows to `std/mime_tests.blood` (`[Case; 90]`
    to `[Case; 92]`, between `gif` and `gz`), where the table loop asserts
    `from_extension` for both bare and single-leading-dot forms.

    Closes #12475

    ## Verification

    Verified on macOS arm64 with `blood 0.0.27` and `BLOOD_STD_STORE=0` (so
    the workspace `std/mime/lib.blood` is compiled rather than the sealed
    `std-store`):

    ```sh
    BLOOD_JOBS=1 BLOOD_STD_STORE=0 blood test std/mime_tests.blood
    # passed=13 failed=0

    BLOOD_JOBS=1 BLOOD_STD_STORE=0 BLOOD_RT_SCRUB=1 blood test std/mime_tests.blood
    # passed=13 failed=0

    BLOOD_JOBS=1 BLOOD_STD_STORE=0 BLOOD_RT_NOCACHE=1 blood test std/mime_tests.blood
    # passed=13 failed=0

    BLOOD_JOBS=1 BLOOD_STD_STORE=0 blood check std/mime/lib.blood std/mime_tests.blood
    # ok: check

    BLOOD_JOBS=1 BLOOD_STD_STORE=0 blood lint std/mime/lib.blood std/mime_tests.blood
    # ok: 0 lint findings (baseline on std/mime_tests.blood: 0)

    BASE_REF=5724a54d76cceb309858419f24739f604f5f4a21 blood-dev kaizen --strict
    # exit 0
    ```

    ## Checklist

    - [x] Focused regression test added (`std/mime_tests.blood`).
    - [x] `blood check`, focused `blood test`, and `blood lint` pass on the
    touched files.
    - [x] No local paths, machine names, secrets, or generated files in the
    diff.
    - [x] **New cache/domain?** None added.
    - [x] **New hash/key?** None added.
    - [x] **Duplicate or workaround?** Extends the canonical `ENTRIES` table
    in `std/mime/lib.blood` and the existing `cases` table in
    `std/mime_tests.blood`.
    - [x] **New/changed `pub` API?** None (`api-diff 0/0/0`).
    - [x] **New env var/flag/bypass?** None added.
    - [x] **Correctness, proof, rent?** Strict ASCII sort order preserved
    (`"gif" < "glb" < "gltf" < "gz"`); covered by `std/mime_tests.blood`,
    `BLOOD_RT_SCRUB=1`, and `BLOOD_RT_NOCACHE=1` runs.'';

  bloodSrc = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    inherit rev;
    hash = "sha256-zrrGGLIhVESmj6Yd/4zyQJtJrrpoHn4gO2+DwNsaMEE=";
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
      sha256 = "6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b";
    };
    aarch64-linux = {
      host = "linux-arm64";
      sha256 = "657610f36a2c0b04148a651f2f1308f58ef304e11f2991a4b7e0ad2207db1bce";
    };
    aarch64-darwin = {
      host = "macos-arm64";
      sha256 = "67037f4b13d6e8eacfd9f320dac2a02f9f6fe393263bed06d02ba281db2d9ee1";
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
