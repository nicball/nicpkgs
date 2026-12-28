{ stdenv, rustPlatform }:

let nv = <nv>.mdbook-epub; in

rustPlatform.buildRustPackage {
  inherit (nv) pname version src;
  doCheck = false;
  cargoLock = nv.cargoLock."Cargo.lock";
}
