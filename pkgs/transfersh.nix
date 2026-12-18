{ buildGoModule
, stdenv
}:

let nv = <nicpkgs>.nv-sources.${stdenv.hostPlatform.system}.transfersh; in

buildGoModule {
  inherit (nv) pname version src;
  vendorHash = "sha256-nYvzJbfd48S/pMT8bxC2V1xTw6barllNEwcihmefyBM=";
}
