{ buildGoModule, olm, stdenv }:

let nv = <nicpkgs>.nv-sources.${stdenv.hostPlatform.system}.mautrix-telegram; in

buildGoModule rec {
  inherit (nv) pname version src;
  buildInputs = [ olm ];
  vendorHash = "sha256-84NDhpbqWoMlXIZCUS/XXi5glP0odiiX+zJ8uBfXfxQ=";
  ldflags = [
    "-s"
    "-w"
    "-X"
    "main.Tag=${version}"
  ];
  doCheck = false;
  meta = {
    mainProgram = "mautrix-telegram";
  };
}
