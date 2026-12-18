{ cosmobot, pantalaimon, dinit, nodejs, dbus, writeShellScript, writeShellScriptBin, writeText, lib, runCommand }:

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

  services-dir = runCommand "dinit-services" {} ''
    mkdir $out

    cat > $out/boot <<EOF
    type = internal
    depends-on = cosmobot
    EOF

    ln -s ${service-config "cosmobot" "cosmobot serve --config cosmobot.toml" [ "pantalaimon" "opencode-proxy" ]} $out/cosmobot
    ln -s ${service-config "pantalaimon" "${pantalaimon-with-dbus} -c pantalaimon.conf" [ "dbus" ]} $out/pantalaimon
    ln -s ${service-config "opencode-proxy" "opencode-proxy" []} $out/opencode-proxy
    ln -s ${service-config "dbus" "${dbus}/bin/dbus-daemon --session --nofork --nopidfile --address=unix:path=/data/dbus" []} $out/dbus
  '';

  opencode-proxy = writeShellScriptBin "opencode-proxy" ''
    exec ${nodejs}/bin/node ${./opencode-proxy.mjs}
  '';

  pantalaimon-with-dbus = writeShellScript "pantalaimon-with-dbus" ''
    export DBUS_SESSION_BUS_ADDRESS=unix:path=/data/dbus
    exec pantalaimon "$@"
  '';

in

cosmobot.overrideFHS (prev: {
  runScript = start-dinit;
  targetPkgs = tpkgs: with tpkgs; prev.targetPkgs tpkgs ++ [
    (pantalaimon.overrideAttrs { meta.knownVulnerabilities = []; })
    opencode-proxy
    # DON'T put dbus here. it writes unusable session config to /etc.
  ];
  extraBwrapArgs = prev.extraBwrapArgs ++ [
    "--symlink /.host-etc/dbus-1 /etc/dbus-1"
  ];
})
