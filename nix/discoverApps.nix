{
  lib,
  appsDir,
}:

let
  extractField =
    field: content:
    let
      lines = lib.splitString "\n" content;
      matches = lib.concatMap (
        line:
        let
          m = builtins.match "[[:space:]]*${field}:[[:space:]]*\"([^\"]+)\".*" line;
        in
        if m == null then [ ] else [ (builtins.head m) ]
      ) lines;
    in
    if matches == [ ] then null else builtins.head matches;

  entries = if builtins.pathExists appsDir then builtins.readDir appsDir else { };

  appDirs = lib.filterAttrs (
    dir: type: type == "directory" && builtins.pathExists (appsDir + "/${dir}/package.blood")
  ) entries;

  parseApp =
    dir: _:
    let
      path = appsDir + "/${dir}";
      manifest = builtins.readFile (path + "/package.blood");
      parsedName = extractField "name" manifest;
      name = if parsedName != null then parsedName else dir;
      parsedEntry = extractField "entry" manifest;
      entry = if parsedEntry != null then parsedEntry else "${name}.main";
    in
    lib.nameValuePair name {
      inherit
        name
        entry
        dir
        path
        ;
    };
in
lib.mapAttrs' parseApp appDirs
