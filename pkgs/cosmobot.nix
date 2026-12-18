{ stdenv, haskell, fetchFromGitHub, haskellPackages, buildFHSEnv }:

let

  dontCheck = haskell.lib.dontCheck;

  inherit (<nicpkgs>.nv-sources.${stdenv.hostPlatform.system}.cosmobot) src;

  hpkgs = haskellPackages.override {
    overrides = self: super: {
      selda-sqlite = haskell.lib.doJailbreak super.selda-sqlite;
      typed-process-effectful = dontCheck (super.typed-process-effectful.overrideAttrs { meta.broken = false; });
      katip-effectful = dontCheck (self.callCabal2nix "katip-effectful" <nicpkgs>.nv-sources.${stdenv.hostPlatform.system}.katip-effectful.src {});
      cosmocore = dontCheck (hpkgs.callCabal2nix "cosmocore" "${src}/cosmocore" {});
      cosmobot = dontCheck ((hpkgs.callCabal2nix "cosmobot" "${src}/cosmobot" {}).overrideAttrs { prePatch = "cp ${src}/CHANGELOG.md ."; });
    };
  };

  cosmobot-fhs = buildFHSEnv {
    name = "cosmobot-fhs";
    executableName = "cosmobot";
    runScript = "cosmobot";
    targetPkgs = tpkgs: with tpkgs; [
      python3
      git
      tree
      typst
      bubblewrap
      util-linux
      hpkgs.cosmobot
    ];
    privateTmp = true;
    extraBwrapArgs = [
      "--unshare-all --share-net"
      ''--bind "$(pwd)" /data''
      "--chdir /data"
      "--clearenv"
      ''--setenv https_proxy "$https_proxy"''
      ''--setenv no_proxy "$no_proxy"''
      "--setenv HOME /data"
      "--setenv SHELL /bin/bash"
      ''--setenv TERM "$TERM"''
    ];
    chdirToPwd = false;
    extraPreBwrapCmds = "ignored+=(/*)";
  };

in

cosmobot-fhs // { overrideFHS = cosmobot-fhs.override; }
