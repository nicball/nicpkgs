self: super:
let
  inherit (self) callPackage lib qt6Packages system;
  import-with-nv = path:
    let scope = {
      import = import-with-nv;
      __findFile = sp: f:
        if f == "nv"
          then callPackage ../_sources/generated.nix {}
          else builtins.findFile sp f;
    }; in scopedImport scope path;
  get-flake = import ../get-flake.nix;
in
{
  nicpkgs-scaling           = 1;
  piqueserver               = callPackage (import-with-nv ./piqueserver) {};
  terraria-server           = callPackage (import-with-nv ./terraria-server.nix) {};
  armake2                   = callPackage (import-with-nv ./armake2.nix) {};
  mdbook-epub               = callPackage (import-with-nv ./mdbook-epub.nix) {};
  rust-reference            = callPackage (import-with-nv ./rust-reference.nix) {};
  rust-async-book           = callPackage (import-with-nv ./rust-async-book.nix) {};
  wayland-book              = callPackage (import-with-nv ./wayland-book) {};
  lilypondbot               = callPackage (import-with-nv ./lilypondbot) {};
  kindle-tool               = callPackage (import-with-nv ./kindle-tool.nix) {};
  screenshot                = callPackage (import-with-nv ./screenshot) {};
  aria2                     = callPackage (import-with-nv ./aria2.nix) { inherit super; };
  cloudflare-ddns           = callPackage (import-with-nv ./cloudflare-ddns) {};
  ufs-utils                 = callPackage (import-with-nv ./ufs-utils.nix) {};
  rime-table-bin-decompiler = callPackage (import-with-nv ./rime-table-bin-decompiler.nix) {};
  lean-doc                  = callPackage (import-with-nv ./lean-doc.nix) {};
  helix-doc                 = callPackage (import-with-nv ./helix-doc) {};
  alchitry-lab              = callPackage (import-with-nv ./alchitry-lab.nix) {};
  InsydeImageExtractor      = callPackage (import-with-nv ./InsydeImageExtractor.nix) {};
  flowerss-bot              = callPackage (import-with-nv ./flowerss-bot.nix) {};
  pandoc-static             = callPackage (import-with-nv ./pandoc-static.nix) {};
  mirai-console-loader      = callPackage (import-with-nv ./mirai-console-loader.nix) {};
  matrix-qq                 = callPackage (import-with-nv ./matrix-qq.nix) {};
  factorio-headless         = callPackage (import-with-nv ./factorio-headless) {};
  factorio-bot              = ((get-flake "factorio-bot").overlays.default self super).midymidy-factorio-webservice;
  fvckbot                   = ((get-flake "fvckbot").overlays.default self super).fvckbot;
  wiwikwlh                  = callPackage (import-with-nv ./wiwikwlh.nix) {};
  transfersh                = callPackage (import-with-nv ./transfersh.nix) {};
  rust-rfcs                 = callPackage (import-with-nv ./rust-rfcs.nix) {};
  rescript-language-server  = callPackage (import-with-nv ./rescript-language-server.nix) {};
  monaco-ttf                = callPackage (import-with-nv ./monaco-ttf) {};
  libjit                    = callPackage (import-with-nv ./libjit.nix) {};
  adaptive-cpp              = callPackage (import-with-nv ./adaptive-cpp.nix) {};
  opencl-benchmark          = callPackage (import-with-nv ./opencl-benchmark.nix) {};
  kakounePlugins            = lib.recurseIntoAttrs (callPackage (import-with-nv ./kakoune-plugins) { inherit super; });
  hexcore-link              = callPackage (import-with-nv ./hexcore-link.nix) {};
  nutstore-client           = callPackage (import-with-nv ./nutstore-client.nix) {};
  nutstore-nautilus         = callPackage (import-with-nv ./nutstore-nautilus.nix) {};
  uudeck                    = callPackage (import-with-nv ./uudeck.nix) {};
  torrent-file-editor       = qt6Packages.callPackage (import-with-nv ./torrent-file-editor.nix) {};
  obinskit                  = callPackage (import-with-nv ./obinskit.nix) {};
  mautrix-telegram          = callPackage (import-with-nv ./mautrix-telegram.nix) {};
  mautrix-napcat            = callPackage (import-with-nv ./mautrix-napcat.nix) {};
  waybar                    = callPackage (import-with-nv ./waybar) { inherit super; };
  kitty                     = callPackage (import-with-nv ./kitty) { inherit super; };
  dunst                     = callPackage (import-with-nv ./dunst) { inherit super; };
  fish                      = callPackage (import-with-nv ./fish.nix) { inherit super; };
  kakoune                   = callPackage (import-with-nv ./kakoune) { inherit super; };
  rofi                      = callPackage (import-with-nv ./rofi) { inherit super; };
  instaepub                 = (get-flake "instaepub").packages.${self.stdenv.hostPlatform.system}.instaepub;
  cosmobot                  = callPackage (import-with-nv ./cosmobot.nix) {};
  cosmobot-bundle           = callPackage (import-with-nv ./cosmobot-bundle) {};
  make-jail                 = callPackage (import-with-nv ./make-jail.nix) {};
}
