{ lib, bubblewrap, runCommand, writeShellScript, writeText }:

{ name
, executable-name ? name
, command ? "/bin/sh"
, passthru-paths ? []
, jail ? "$HOME/.jail/${name}"
, extra-install-commands ? ""
, meta ? {}
}:

let

  bind-path = spec:
    if lib.isStringLike spec then
      bind-path { path = spec; }
    else
      let
        method = if spec.readonly or false then "--ro-bind" else "--bind";
        suffix = if spec.allow-fail or false then "-try" else "";
      in
      ''${method}${suffix} "${spec.path}" "${spec.path}"'';

  user-sockets = [ "bus" "doc" "pulse/native" "pipewire-0" "\${WAYLAND_DISPLAY:-wayland-1}" ];

  etc-entries =
    let
      files = [
        # NixOS Compatibility
        "static"
        "nix" # mainly for nixVersions.git users, but also for access to nix/netrc
        # Shells
        "shells"
        "bashrc"
        "zshenv"
        "zshrc"
        "zinputrc"
        "zprofile"
        # Users, Groups, NSS
        "passwd"
        "group"
        "shadow"
        "hosts"
        "resolv.conf"
        "nsswitch.conf"
        # User profiles
        "profiles"
        "profile"
        "profile.d"
        # Sudo & Su
        "login.defs"
        "sudoers"
        "sudoers.d"
        # Time
        "localtime"
        "zoneinfo"
        # Other Core Stuff
        "machine-id"
        "os-release"
        # PAM
        "pam.d"
        # Fonts
        "fonts"
        # ALSA
        "alsa"
        "asound.conf"
        # SSL
        "ssl/certs"
        "ca-certificates"
        "pki"
        # Custom dconf profiles
        "dconf"
        # EGL platform definitions (required by nvidia-x11)
        "egl"
      ];
    in
    map (path: "/etc/${path}") files;

  linyaps-file = writeText "linyaps-bwrap" ''
    [Application]
    Id=local.jail.${name}
    [Instance]
    Id=jail-${name}-instance-0
    [Context]
    Network=shared
  '';

  exe = writeShellScript "${name}-bwrap" ''
    ro_mounts=()
    symlinks=()

    [[ ! -d "${jail}" ]] && mkdir -p "${jail}"

    for i in /run/current-system/sw /bin /usr/bin; do
      ro_mounts+=(--ro-bind-try "$i" "$i")
    done

    # propagate /etc from the actual host if nested
    if [[ -e /.host-etc ]]; then
      ro_mounts+=(--ro-bind /.host-etc /.host-etc)
    else
      ro_mounts+=(--ro-bind /etc /.host-etc)
    fi

    # link selected etc entries from the actual root
    for i in ${lib.escapeShellArgs etc-entries}; do
      if [[ -e $i ]]; then
        symlinks+=(--symlink "/.host-etc/''${i#/etc/}" "$i")
      fi
    done

    declare -a x11_args
    x11_args+=(--tmpfs /tmp/.X11-unix)

    # Try to guess X socket path. This doesn't cover _everything_, but it covers some things.
    if [[ "$DISPLAY" == *:* ]]; then
      # recover display number from $DISPLAY formatted [host]:num[.screen]
      display_nr=''${DISPLAY/#*:} # strip host
      display_nr=''${display_nr/%.*} # strip screen
      local_socket=/tmp/.X11-unix/X$display_nr
      x11_args+=(--ro-bind-try "$local_socket" "$local_socket")
    fi

    # dbus-run-session puts the socket in /tmp
    IFS=";" read -ra addrs <<<"$DBUS_SESSION_BUS_ADDRESS"
    for addr in "''${addrs[@]}"; do
      [[ "$addr" == unix:* ]] || continue
      IFS="," read -ra parts <<<"''${addr#unix:}"
      for part in "''${parts[@]}"; do
        printf -v part '%s' "''${part//\\/\\\\}"
        printf -v part '%b' "''${part//%/\\x}"
        [[ "$part" == path=/tmp/* ]] || continue
        x11_args+=(--ro-bind-try "''${part#path=}" "''${part#path=}")
      done
    done

    if [[ -n "$XAUTHORITY" ]]; then
      ro_mounts+=(--ro-bind-try "$XAUTHORITY" "$XAUTHORITY")
    fi

    XDG_CONFIG_HOME="''${XDG_CONFIG_HOME:-$HOME/.config}"

    cmd=(
      ${bubblewrap}/bin/bwrap
      --unshare-all --share-net
      --bind "${jail}" "$HOME"
      --chdir "$HOME"
      --dev-bind /dev /dev
      --proc /proc
      --die-with-parent
      --bind /nix /nix
      --tmpfs /tmp
      --tmpfs /etc
      "''${ro_mounts[@]}"
      "''${symlinks[@]}"
      "''${x11_args[@]}"
      ${lib.concatMapStringsSep "\n  " bind-path passthru-paths}
      ${lib.concatMapStringsSep "\n  " (s: ''--ro-bind-try /run/user/$UID/"${s}" /run/user/$UID/"${s}"'') user-sockets}
      --ro-bind ${linyaps-file} /.linyaps
      --ro-bind-try /run/dbus/system_bus_socket /run/dbus/system_bus_socket
      --ro-bind-try /etc/dbus-1 /etc/dbus-1
      --ro-bind-try /run/opengl-driver /run/opengl-driver
      --ro-bind /sys /sys
      --ro-bind-try "$XDG_CONFIG_HOME/mimeapps.list" "$XDG_CONFIG_HOME/mimeapps.list"
      --tmpfs /dev/shm
      --
      ${command}
    )
    exec "''${cmd[@]}"
  '';

in

runCommand name { inherit meta; } ''
  mkdir -p $out/bin
  ln -s ${exe} $out/bin/${executable-name}
  ${extra-install-commands}
''
