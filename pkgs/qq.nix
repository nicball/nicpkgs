{ super, writeText, runCommandCC }:

let
  noTtyC = writeText "no-tty.c" ''
    #define _GNU_SOURCE
    #include <errno.h>
    #include <termios.h>
    #include <unistd.h>
    int isatty(int fd) { (void) fd; return 0; }
    int tcgetattr(int fd, struct termios *t) { (void) fd; (void) t; errno = ENOTTY; return -1; }
  '';
  qqNoTtyShim = runCommandCC "qq-no-tty-shim.so" { } ''
    $CC -shared -fPIC -O2 -Wall -o $out ${noTtyC}
  '';
in

super.qq.overrideAttrs (prev: {
  postInstall = (prev.postInstall or "") + ''
    wrapProgram $out/bin/qq --prefix LD_PRELOAD : ${qqNoTtyShim}
  '';
})
