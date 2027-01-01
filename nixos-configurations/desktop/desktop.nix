{ pkgs, lib, config, ... }:

{

  # KDE
  services.desktopManager.plasma6.enable = true;
  services.displayManager.plasma-login-manager.enable = true;
  networking.networkmanager.enable = true;
  users.users.nicball.extraGroups = [ "networkmanager" ];

  # brightness control
  hardware.i2c.enable = true;

  # nic.window-managers = {
  #   enable = true;
  #   # niri.enable = true;
  #   # sway = {
  #   #   enable = true;
  #   #   use-swayfx = true;
  #   # };
  #   hyprland.enable = true;
  #   scaling = {
  #     enable = true;
  #     factor = 1.5;
  #   };
  #   cursor-size = 32;
  #   wallpaper.enable = true;
  #   browser = "firefox";
  # };
  # nic.waybar.enable = true;
  # nic.greetd = {
  #   enable = true;
  #   auto-login = {
  #     enable = true;
  #     user = "nicball";
  #   };
  # };

  programs.ssh.setXAuthLocation = true;

  # Steam
  programs.steam = {
    enable = true;
    fontPackages = with pkgs; [ source-han-sans ];
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  # Keyboard driver
  nic.hexcore-link.enable = true;
  nic.keychron.enable = true;

  # kde-connect
  # programs.kdeconnect.enable = true;

  # Input methods
  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5 = {
      addons = with pkgs; [ fcitx5-rime ];
      waylandFrontend = true;
    };
  };

  # Sound
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    wireplumber.extraConfig = {
      disable-headset = {
        "wireplumber.settings"."bluetooth.autoswitch-to-headset-profile" = false;
        "monitor.bluez.properties"."bluez5.roles" = [ "a2dp_sink" "a2dp_source" ];
      };
    };
  };
  hardware.bluetooth.enable = true;

  # Fonts
  fonts.packages = with pkgs; [
    source-han-sans source-han-serif
    source-code-pro
    font-awesome_5
    mononoki
    julia-mono
    noto-fonts noto-fonts-cjk-sans noto-fonts-cjk-serif
  ];
  # Prefer Simplified Chinese Fonts
  fonts.fontconfig = {
    defaultFonts = {
      serif = [ "Noto Serif" "Noto Serif CJK SC" "DejaVu Serif" ];
      sansSerif = [ "Noto Sans" "Noto Sans CJK SC" "DejaVu Sans" ];
      monospace = [ "DejaVu Sans Mono" "Noto Sans Mono" "Noto Sans CJK SC" ];
    };
    localConf = ''
      <?xml version='1.0'?>
      <!DOCTYPE fontconfig SYSTEM 'urn:fontconfig:fonts.dtd'>
      <fontconfig>
        <alias>
          <family>Noto Sans</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans CJK SC</family>
          </prefer>
        </alias>
        <alias>
          <family>Noto Serif</family>
          <prefer>
            <family>Noto Serif</family>
            <family>Noto Serif CJK SC</family>
          </prefer>
        </alias>
      </fontconfig>
    '';
  };
  # Monaco
  # fonts.fontconfig.localConf = ''
  #   <?xml version="1.0"?>
  #   <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
  #   <fontconfig>
  #     <match target="scan">
  #       <test name="family">
  #         <string>Monaco</string>
  #       </test>
  #       <edit name="spacing">
  #         <int>90</int>
  #       </edit>
  #     </match>
  #   </fontconfig>
  # '';

  # misc programs
  environment.systemPackages = with pkgs; [
    # GUI stuff

    # Utility
    # zen-browser
    firefox
    wl-clipboard
    google-chrome
    localsend
    kitty

    # Social
    telegram-desktop
    element-desktop
    (let qq = pkgs.qq.override { commandLineArgs = "--disable-seccomp-filter-sandbox"; }; in make-jail {
      name = "qq";
      command = "${qq}/bin/qq";
      extra-install-commands = ''
        mkdir $out/share
        ln -s ${qq}/share/icons $out/share/icons
        ln -s ${qq}/share/applications $out/share/applications
      '';
    })

    # Multimedia
    mpv obs-studio # tigervnc
    # yesplaymusic
    foliate

    # Document
    # libreoffice # calibre

    # Game
    uudeck prismlauncher umu-launcher # lutris gamescope openttd minecraft fabric-installer
  ];

  xdg.mime.defaultApplications = {
    "x-scheme-handler/http"  = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "text/html"              = "firefox.desktop";
    "application/xhtml+xml"  = "firefox.desktop";
  };

  nixpkgs.config.permittedInsecurePackages = [
    "electron-39.8.10"
  ];

  services.gnome.gnome-keyring.enable = true;

}
