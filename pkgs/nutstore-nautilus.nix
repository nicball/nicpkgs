{ stdenv, fetchurl, autoconf, automake, libtool, pkg-config, nautilus, atk, glib }:

# Upstream still makes configure hard-require the (completely unused) gtk2/gdk-2.0
# build deps. The AUR package patches that check out of configure.ac rather than
# building against gtk2, which is deprecated in nixpkgs. The leftover
# <gdk/gdk.h> include in src/nutstore.c then resolves against gtk4, which comes
# in through nautilus.dev's propagated inputs.
stdenv.mkDerivation {
  pname = "nutstore-nautilus";
  version = "6.4.3";
  src = fetchurl {
    url = "https://pkg-cdn.jianguoyun.com/static/exe/installer/6.4.3/nutstore_client-6.4.3-linux-src-installer-public.tar.gz";
    hash = "sha256-iBbZEyTSNGlm4AGZgapuXflLsaAWrFFGNm3qN9L0s84=";
  };
  nativeBuildInputs = [ autoconf automake libtool pkg-config ];
  buildInputs = [ nautilus.dev atk glib ];
  postPatch = ''
    substituteInPlace configure.ac \
      --replace-fail 'PKG_CHECK_MODULES([GDK]' '#PKG_CHECK_MODULES([GDK]'
  '';
  preConfigure = "source ./update-toolchain.sh; set +u";
  configureFlags = [ "--with-nautilus-extension-dir=$(out)/lib/nautilus/extension-4" ];
}
