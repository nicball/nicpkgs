{ lib, buildFHSEnv, symlinkJoin, writeTextDir, runCommand }:

{ name
, executableName ? name
, runScript ? "/bin/bash"
, passthruEnv ? []
, passthruPaths ? []
, targetPkgs ? _: []
, jail ? "$PWD"
, gui ? true
, extraInstallCommands ? ""
}:

let

  bindPath = spec:
    if lib.isStringLike spec then
      bindPath { path = spec; }
    else
      let
        method = if spec.readonly or false then "--ro-bind" else "--bind";
        suffix = if spec.allowFail or false then "-try" else "";
      in
      ''${method}${suffix} "${spec.path}" "${spec.path}"'';

  userSockets = [ "bus" "doc" "pulse/native" "pipewire-0" "\${WAYLAND_DISPLAY:-wayland-1}" ];

  guiArgs = map (s: ''--ro-bind-try /run/user/$UID/"${s}" /run/user/$UID/"${s}"'') userSockets
    ++ [
      ''--setenv WAYLAND_DISPLAY "$WAYLAND_DISPLAY"''
      ''--setenv DISPLAY "$DISPLAY"''
      ''--setenv DBUS_SESSION_BUS_ADDRESS "$DBUS_SESSION_BUS_ADDRESS"''
      "--ro-bind-try /run/dbus/system_bus_socket /run/dbus/system_bus_socket"
      "--ro-bind-try /etc/dbus-1 /etc/dbus-1"
      ''--ro-bind-try "$XAUTHORITY" "$XAUTHORITY"''
      ''--setenv XAUTHORITY "$XAUTHORITY"''
      "--dev-bind-try /dev/dri /dev/dri"
      "--ro-bind-try /run/opengl-driver /run/opengl-driver"
      "--tmpfs /dev/shm"
    ];

in

buildFHSEnv {
  inherit name executableName runScript extraInstallCommands;
  targetPkgs = tpkgs: with tpkgs; [ ] ++ targetPkgs tpkgs;
  privateTmp = true;
  extraBwrapArgs = [
    "--unshare-all --share-net"
    ''--bind "${jail}" "$HOME"''
    ''--chdir "$HOME"''
    "--clearenv"
    "--setenv SHELL /bin/bash"
    ''--setenv HOME "$HOME"''
    "--setenv TERM xterm"
    ''--setenv LANG "$LANG"''
  ] ++ map (e: ''--setenv ${e} "''$${e}"'') passthruEnv
    ++ map bindPath passthruPaths
    ++ lib.optionals gui guiArgs;
  chdirToPwd = false;
  extraPreBwrapCmds = ''
    [[ ! -d "${jail}" ]] && mkdir -p "${jail}"
    ignored+=(/*)
    HOME="''${HOME:-/data}"
    XAUTHORITY="''${XAUTHORITY:-/nonexistent}"
  '';
}
