{ stdenv, glibc }:

let nv = <nv>.ufs-utils; in

stdenv.mkDerivation {
  inherit (nv) pname version src;
  nativeBuildInputs = [ glibc.static ];
  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp ufs-utils $out/bin
    runHook postInstall
  '';
}
