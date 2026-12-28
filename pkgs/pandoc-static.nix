{ stdenv }:

let
  version = <nv>.pandoc-static-amd64.version;
  name = "pandoc-${version}";
  srcs = {
    "x86_64-linux" = <nv>.pandoc-static-amd64.src;
    "aarch64-linux" = <nv>.pandoc-static-arm64.src;
  };
in

stdenv.mkDerivation {
  inherit (<nv>.pandoc-static-amd64) version;
  pname = "pandoc";
  src = srcs.${stdenv.hostPlatform.system};
  buildPhase = ''
    mkdir $out
    mv * $out
  '';
  meta.platforms = builtins.attrNames srcs;
}
