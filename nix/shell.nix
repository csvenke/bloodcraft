{
  mkShell,
  nixd,
  clang,
  blood,
}:

mkShell {
  packages = [
    blood
    clang
    nixd
  ];

  shellHook = ''
    export BLOOD_CC="''${BLOOD_CC:-${clang}/bin/clang}"
    export BLOOD_STD_STORE="${blood}/libexec/blood/std-store"

    # Link the bundled Blood skill from the pinned toolchain so agents always
    # read the exact docs/signatures for the active Blood version without
    # vendoring upstream files in git.
    skill_target="${blood}/libexec/blood/share/skill"
    if [ -d "$skill_target" ]; then
      mkdir -p .agents/skills
      if [ ! -L .agents/skills/blood ] || [ "$(readlink .agents/skills/blood)" != "$skill_target" ]; then
        rm -rf .agents/skills/blood
        ln -s "$skill_target" .agents/skills/blood
      fi
    fi
  '';
}
