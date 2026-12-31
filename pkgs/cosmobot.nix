{ stdenv, lib, haskell, fetchFromGitHub, haskellPackages, writeShellScript, make-jail
, python3, git, tree, typst, bubblewrap, util-linux
, extra-env-pkgs ? [], command ? "cosmobot", extra-bwrap-args ? []
}:

let

  dontCheck = haskell.lib.dontCheck;

  inherit (<nv>.cosmobot) src;

  hpkgs = haskellPackages.override {
    overrides = self: super: {
      selda-sqlite = haskell.lib.doJailbreak (super.selda-sqlite.overrideAttrs { meta.broken = false; });
      typed-process-effectful = dontCheck (super.typed-process-effectful.overrideAttrs { meta.broken = false; });
      katip-effectful = dontCheck (self.callCabal2nix "katip-effectful" <nv>.katip-effectful.src {});
      cosmocore = dontCheck (hpkgs.callCabal2nix "cosmocore" "${src}/cosmocore" {});
      cosmobot = dontCheck ((hpkgs.callCabal2nix "cosmobot" "${src}/cosmobot" {}).overrideAttrs { prePatch = "cp ${src}/CHANGELOG.md ."; });
    };
  };

  env-pkgs = [
    python3
    git
    tree
    typst
    bubblewrap
    util-linux
    hpkgs.cosmobot
  ] ++ extra-env-pkgs;

in

make-jail {
  name = "cosmobot-fhs";
  command = writeShellScript "cosmobot" ''
    PATH="${lib.makeBinPath env-pkgs}":"$PATH"
    exec ${command}
  '';
  jail = "$PWD";
  inherit extra-bwrap-args;
}
