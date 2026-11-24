{
  lib,
  buildFHSEnv,
  stdenv,
  fetchurl,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  glib,
  gtk3,
  libGL,
  libdrm,
  libgbm,
  libgcc,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  libxrender,
  libxshmfence,
  libxtst,
  libxxf86vm,
  nspr,
  nss,
  pango,
  systemdLibs,
  udev,
  zlib,
}:
let
  pname = "rev-hardware-client";
  version = "1.4.2";

  rhc2-unwrapped = stdenv.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;
    src = fetchurl {
      url = "https://rhc2.revrobotics.com/download/rev-hardware-client-${version}-linux-amd64.tar.gz";
      hash = "sha256-9FI8UhMI11SvNKF5+V/hlNNQYzeqCwqQZr1I5bz9nDU=";
    };

    dontBuild = true;

    installPhase = ''
      runHook preInstall

      mkdir -p $out/opt/rev-hardware-client $out/bin $out/share
      cp -r * $out/opt/rev-hardware-client/

      ln -s $out/opt/rev-hardware-client/bin/rev-hardware-client $out/bin/rev-hardware-client
      ln -s $out/opt/rev-hardware-client/bin/rev-hardware-client $out/bin/rev-hardware-client-2

      if [ -d $out/opt/rev-hardware-client/share ]; then
        cp -r $out/opt/rev-hardware-client/share/* $out/share/
        substituteInPlace $out/share/applications/com.revrobotics.revui.rev-hardware-client.desktop \
          --replace-fail Exec=/usr/lib/rev-robotics/rev-hardware-client/bin/rev-hardware-client Exec=rev-hardware-client
      fi

      runHook postInstall
    '';
  };
in
buildFHSEnv {
  inherit pname version;

  targetPkgs = pkgs: [
    rhc2-unwrapped

    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    glib
    gtk3
    libGL
    libdrm
    libgbm
    libgcc
    libx11
    libxcb
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxkbcommon
    libxrandr
    libxrender
    libxshmfence
    libxtst
    libxxf86vm
    nspr
    nss
    pango
    stdenv.cc.cc
    systemdLibs
    udev
    zlib
  ];

  runScript = "rev-hardware-client";

  extraInstallCommands = ''
    mkdir -p $out/share
    cp -r ${rhc2-unwrapped}/share/* $out/share/
    ln -s $out/bin/rev-hardware-client $out/bin/rev-hardware-client-2
  '';

  meta = with lib; {
    description = "REV Hardware Client 2 for managing REV Robotics devices";
    homepage = "https://docs.revrobotics.com/rev-hardware-client-2";
    platforms = [ "x86_64-linux" ];
    mainProgram = "rev-hardware-client";
  };
}
