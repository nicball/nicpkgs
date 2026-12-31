<nixpkgs>.lib.nixosSystem rec {
  system = "x86_64-linux";
  modules = [
    <nicpkgs>.nixosModules.default
    <nix-index-database>.nixosModules.nix-index
    <agenix>.nixosModules.default
    ./hardware-configuration.nix
    ./desktop.nix
    ./services.nix
    ./intel.nix
    ../common.nix
    ../common/network.nix
    ({
      networking.hostName = "nixos-nuc";
      age.identityPaths = [ "/home/nicball/.agenix.key" ];
    })
  ];
}
