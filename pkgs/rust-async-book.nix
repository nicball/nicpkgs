{ stdenv
, mdbook-epub
}:

let nv = <nv>.rust-async-book; in

stdenv.mkDerivation {
  inherit (nv) pname src;
  version = "unstable-${nv.date}";
  dontConfigure = true;
  dontBuild = true;
  nativeBuildInputs = [ mdbook-epub ];
  installPhase = ''
    runHook preInstall
    mkdir $out
    mdbook-epub --standalone
    mv book/epub/*.epub $out/
    runHook postInstall
  '';
}
