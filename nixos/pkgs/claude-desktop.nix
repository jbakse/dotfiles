# Claude Desktop (Linux beta), repackaged from Anthropic's official arm64 .deb.
# Anthropic only supports Ubuntu/Debian, so this is unofficial packaging of the
# official app. Built for arm64 (the VM) and amd64 (nixbox). To update: find the newest
# version in both
#   https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-arm64/Packages
#   https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
# and copy its Version and each SHA256 here.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libappindicator-gtk3,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libsecret,
  libuuid,
  libxkbcommon,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  xdg-utils,
  libx11,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  libxtst,
  libxcb,
}:
stdenv.mkDerivation rec {
  pname = "claude-desktop";
  version = "5.11492.5";

  src =
    let
      debs = {
        aarch64-linux = {
          arch = "arm64";
          sha256 = "fe6cd8a70f96b96eb4e6b647300cfaee6aaff4ce133a0fbbe11c2cdb775f5a6a";
        };
        x86_64-linux = {
          arch = "amd64";
          sha256 = "b96208b207e450b740f7dbe304f6077fed80e7f3d37ddd545991c4e8201564cf";
        };
      };
      deb = debs.${stdenv.hostPlatform.system};
    in
    fetchurl {
      url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_${deb.arch}.deb";
      inherit (deb) sha256;
    };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libdrm
    libgbm
    libuuid
    libxkbcommon
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxtst
    libxcb
  ];

  # libraries the app loads at run time rather than linking against
  runtimeDependencies = [
    (lib.getLib systemd)
    libGL
    libnotify
    libsecret
    libappindicator-gtk3
    pipewire
  ];

  # a few bundled helpers (the Cowork VM pieces) want libraries we don't provide;
  # the main app does not need them
  autoPatchelfIgnoreMissingDeps = true;

  dontWrapGApps = true; # wrapped by hand below, so the flags can be added

  unpackPhase = ''
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/lib $out/share
    cp -r usr/lib/claude-desktop $out/lib/
    cp -r usr/share/applications usr/share/icons $out/share/
    # the setuid sandbox helper cannot work from the Nix store; without it the app
    # uses the kernel's user-namespace sandbox instead
    rm -f $out/lib/claude-desktop/chrome-sandbox
    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/lib/claude-desktop/claude-desktop $out/bin/claude-desktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
  '';

  meta = {
    description = "Claude desktop app (Linux beta), repackaged from Anthropic's .deb";
    homepage = "https://code.claude.com/docs/en/desktop-linux";
    license = lib.licenses.unfree;
    platforms = [
      "aarch64-linux"
      "x86_64-linux"
    ];
    mainProgram = "claude-desktop";
  };
}
