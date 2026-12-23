{
  description = "Nicball's package collection";

  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:NixOS/nixpkgs/78cc855faf4382e44b781c23bf9f456b924ef0e2";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    instaepub = {
      url = "github:nicball/instaepub";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, ... }@inputs:
    let
      import-with-brackets = path:
        let scope = {
          import = import-with-brackets;
          __findFile = sp: f:
            if f == "nicpkgs"
              then self
              else builtins.findFile sp f;
        }; in scopedImport scope path;
      overlay = import-with-brackets ./pkgs/all-packages.nix;
    in
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import-with-brackets nixpkgs {
          inherit system;
          overlays = [ overlay ];
          config = {
            allowUnfree = true;
            permittedInsecurePackages = [ "openssl-1.1.1w" "olm-3.2.16" ];
          };
        };
        lib = pkgs.lib;
        filter-pkgset-recursive = f: attrs:
          let go = f: prefixes: attrs:
            let first-level = lib.filterAttrs (k: v: k == "recurseForDerivations" || f (prefixes ++ [ k ]) v) attrs; in
            lib.mapAttrs (k: v: if is-recursive-pkgs v then go f (prefixes ++ [ k ]) v else v) first-level;
          in
          go f [] attrs;
        get-paths-recursive = ps:
          let
            flatten = prefix: ps:
              lib.concatMapAttrs
                (k: v:
                  if k == "recurseForDerivations" then
                    {}
                  else if is-recursive-pkgs v then
                    flatten "${prefix}.${k}" v
                  else
                    { "${prefix}.${k}" = v; })
                ps;
          in
          builtins.map (lib.removePrefix ".") (builtins.attrNames (flatten "" ps));
        filter-my-pkgs = ps:
          let
            skeleton = overlay dummy-pkgs {};
            dummy-pkgs = {
              lib = { inherit (lib) recurseIntoAttrs; };
              callPackage = fnOrPath: additionalArgs:
                let
                  fn = if builtins.isPath fnOrPath then import fnOrPath else fnOrPath;
                  args = lib.mapAttrs (k: v: dummy-pkgs.${k} or 42) (lib.functionArgs fn) // additionalArgs;
                in
                fn args;
            };
          in
          filter-pkgset-recursive (path: _: lib.hasAttrByPath path skeleton) ps;
        is-broken = lib.attrByPath [ "meta" "broken" ] false;
        is-good = system: p: lib.isDerivation p && !is-broken p && lib.meta.availableOn { inherit system; } p;
        is-recursive-pkgs = p: builtins.isAttrs p && (p.recurseForDerivations or false);
        filter-good-pkgs = system: ps: filter-pkgset-recursive (_: p: is-recursive-pkgs p || is-good system p) ps;
        add-push-to-cachix = system: pkgs: ps: ps // {
          push-to-cachix =
            let
              good-pkgs = filter-good-pkgs system ps;
              name-list = lib.concatMapStringsSep " " lib.escapeShellArg (get-paths-recursive good-pkgs);
            in
            pkgs.writeShellApplication {
              name = "push-to-cachix";
              runtimeInputs = with pkgs; [ jq nix ];
              text = ''
                cachix=''${1:?"Please tell me which cachix to push to."}
                for name in ${name-list}; do
                  outputs=$(nix eval --json .#"$name".outputs 2>/dev/null | jq -r '.[]')
                  for out in $outputs; do
                    echo -n "Checking $name^$out... "
                    path=$(nix path-info --json .#"$name"^"$out" 2>/dev/null | jq -r 'keys[]')
                    if nix path-info "$path" --store "https://$cachix.cachix.org" >/dev/null 2>&1; then
                      echo "already exists. Skipping..."
                    else
                      echo "missed. Building..."
                      nix build .#"$name"^"$out"
                      nix path-info --recursive "$path" | cachix push "$cachix"
                    fi
                  done
                done
              '';
            };
        };
        final-pkgs = system: pkgs: filter-good-pkgs system (add-push-to-cachix system pkgs (filter-my-pkgs pkgs));
      in {
        packages = final-pkgs system pkgs;
        packagesCross = builtins.mapAttrs (arch: cpkgs: final-pkgs arch cpkgs) pkgs.pkgsCross;
        nv-sources = pkgs.callPackage ./_sources/generated.nix {};
      }
    ) // {
      overlays.default = overlay;
      nixosModules.default = import-with-brackets ./nixos-modules;
      nixosConfigurations = import-with-brackets ./nixos-configurations;
    };
}
