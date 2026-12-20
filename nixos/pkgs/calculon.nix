# Calculon: a notepad that calculates as you type, with units, money and dates, in
# Soulver's syntax (https://github.com/sprytnyk/calculon). Not in nixpkgs, so built here
# from its Python source at a pinned release (rather than its prebuilt download). Its
# pyproject asks for newer PySide6 and pint than nixpkgs has; nixpkgs' versions are used.
{
  lib,
  python314,
  fetchFromGitHub,
  fetchPypi,
  stdenvNoCC,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  hunspell,
  hunspellDicts,
}:
let
  py = python314.pkgs;

  # Vim keys for Qt text fields, by the same author; Calculon imports it
  side-vim = py.buildPythonPackage rec {
    pname = "side_vim";
    version = "0.3.0";
    format = "wheel";
    src = fetchPypi {
      inherit pname version format;
      dist = "py3";
      python = "py3";
      hash = "sha256-SalCZ4BnZvRTCpkYoyWN9E7HF5BB+qCsBCglomD7dvY=";
    };
    dependencies = [ py.pyside6 ];
    pythonRemoveDeps = [ "pyside6-essentials" ]; # nixpkgs calls it pyside6
  };

  env = python314.withPackages (p: [
    p.pyside6
    p.pint
    p.python-dateutil
    p.tzdata
    side-vim
  ]);
in
stdenvNoCC.mkDerivation rec {
  pname = "calculon";
  version = "1.6.1";

  src = fetchFromGitHub {
    owner = "sprytnyk";
    repo = "calculon";
    rev = "v${version}";
    hash = "sha256-7Qq8+isldiE3iOu5imEQb7RYeOZBFKAMUDNPhB11Coc=";
  };

  nativeBuildInputs = [
    makeWrapper
    copyDesktopItems
  ];

  dontBuild = true; # plain Python: nothing to compile (its Makefile runs their dev tools)

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/calculon $out/share/icons/hicolor/256x256/apps
    cp -r calculon assets $out/share/calculon/
    echo '__version__ = "${version}"' > $out/share/calculon/calculon/_version.py
    cp assets/icon.png $out/share/icons/hicolor/256x256/apps/calculon.png
    # spelling: Calculon looks for Hunspell and its dictionaries
    makeWrapper ${env}/bin/python3 $out/bin/calculon \
      --add-flags "-m calculon" \
      --prefix PYTHONPATH : $out/share/calculon \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ hunspell ]} \
      --prefix DICPATH : ${hunspellDicts.en_US}/share/hunspell
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "calculon";
      desktopName = "Calculon";
      comment = "A notepad that calculates as you type";
      exec = "calculon";
      icon = "calculon";
      categories = [ "Utility" "Calculator" ];
    })
  ];

  meta = {
    description = "A notepad that calculates as you type";
    homepage = "https://github.com/sprytnyk/calculon";
    license = lib.licenses.mit;
    mainProgram = "calculon";
  };
}
