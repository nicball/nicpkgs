{ cosmobot, pantalaimon, dinit, nodejs, dbus, writeShellScript, writeShellScriptBin, writeText, lib, runCommand, linkFarmFromDrvs }:

let

  start-dinit = writeShellScript "start-dinit" ''
    exec ${dinit}/bin/dinit -d ${services-dir} "$@"
  '';

  service-config = name: command: depends:
    writeText name ''
      type = process
      command = ${command}
      working-dir = /data
      ${lib.concatMapStringsSep "\n" (d: "depends-on = ${d}") depends}
      restart = true
      restart-delay = 2
      restart-limit-count = 5
      restart-limit-interval = 60
      stop-timeout = 15
      log-type = file
      logfile = /data/${name}.log
    '';

  services-dir = linkFarmFromDrvs "dinit-services" [
    (writeText "boot" ''
      type = internal
      depends-on = cosmobot
    '')
    (service-config "cosmobot" "cosmobot serve --config cosmobot.toml" [ "pantalaimon" "opencode-proxy" ])
    (service-config "pantalaimon" "pantalaimon -c pantalaimon.conf" [ "dbus" ])
    (service-config "opencode-proxy" "opencode-proxy" [])
    (service-config "dbus" "${dbus}/bin/dbus-daemon --session --nofork --nopidfile --address=unix:path=/data/dbus" [])
  ];

  opencode-proxy = writeShellScriptBin "opencode-proxy" ''
    exec ${nodejs}/bin/node ${./opencode-proxy.mjs}
  '';

in

cosmobot.override {
  command = start-dinit;
  extra-env-pkgs = [
    (pantalaimon.overrideAttrs {
      version = "0.10.5";
      __intentionallyOverridingVersion = true;
      meta.knownVulnerabilities = [];
    })
    opencode-proxy
  ];
  extra-bwrap-args = [ "--bind $PWD /data" ];
}
