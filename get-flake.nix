name:

let
  nv-json = builtins.fromJSON (builtins.readFile ./_sources/generated.json);
  src = nv-json.${name}.src;
in

builtins.getFlake "github:${src.owner}/${src.repo}/${src.rev}"
