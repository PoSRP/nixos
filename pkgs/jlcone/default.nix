{ lib
, stdenv
, fetchurl
, autoPatchelfHook
, glib
, nss
, nspr
, dbus
, atk
, at-spi2-atk
, at-spi2-core
, cups
, gtk3
, pango
, cairo
, libX11
, libXcomposite
, libXdamage
, libXext
, libXfixes
, libXrandr
, mesa
, expat
, libxcb
, libxkbcommon
, systemd
, alsa-lib
}:

stdenv.mkDerivation rec {
  pname = "jlcone";
  version = "1.0.74";

  src = fetchurl {
    url = "https://rs.jlcpcb.com/static/APP/app_version/jlcone-${version}.deb";
    hash = "sha256-0heMl6KVhGYOc0cQv4QPLBOcmHVBvOIQtcDOVxBoO3o=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  buildInputs = [
    glib nss nspr dbus atk at-spi2-atk at-spi2-core cups gtk3 pango cairo
    libX11 libXcomposite libXdamage libXext libXfixes libXrandr
    mesa expat libxcb libxkbcommon systemd alsa-lib
    stdenv.cc.cc.lib
  ];

  unpackPhase = ''
    ar x $src
    tar xf data.tar.xz
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/opt/JLCONE $out/bin $out/share/applications $out/share/icons

    cp -r opt/JLCONE/. $out/opt/JLCONE/
    chmod 755 $out/opt/JLCONE/chrome-sandbox
    rm -f $out/opt/JLCONE/resources/apparmor-profile

    cp usr/share/applications/jlcone.desktop $out/share/applications/
    cp -r usr/share/icons/. $out/share/icons/
    sed -i 's|Exec=/opt/JLCONE/jlcone|Exec=jlcone|' $out/share/applications/jlcone.desktop

    ln -s $out/opt/JLCONE/jlcone $out/bin/jlcone

    runHook postInstall
  '';

  meta = with lib; {
    description = "JLCPCB desktop client";
    homepage = "https://jlcone.com";
    license = licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "jlcone";
  };
}
