{ lib, buildGoModule }:

let nv = <nv>.mautrix-napcat; in

buildGoModule {
  inherit (nv) pname version src;

  vendorHash = "sha256-tg8mKEeTs4HeW3eNZWlN3u0xas9INGI+1UaIhP/58Lc=";

  env.CGO_ENABLED = 1;
  tags = [ "goolm" ];

  ldflags = [
    "-s"
    "-w"
    "-X"
    "main.tag=${nv.version}"
    "-X"
    "main.commit=${nv.version}"
  ];

  doCheck = false;

  meta = {
    description = "QQ-Matrix bridge through NapCat";
    homepage = "https://git.ksqsf.moe/ksqsf/mautrix-napcat";
    license = lib.licenses.mpl20;
    mainProgram = "napcat-bridge";
  };
}
