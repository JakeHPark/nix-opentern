{
  pkgs,
  opentern-src,
  systems,
}:
let
  inherit (pkgs) lib;
  release = lib.importJSON ./release.json;
  system = pkgs.stdenv.hostPlatform.system;
  asset = "opentern-${pkgs.stdenv.hostPlatform.parsed.cpu.name}-unknown-linux-gnu";
  guiLibraries = with pkgs; [
    gtk3
    libglvnd
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    vulkan-loader
    wayland
  ];
  installDesktopFiles = directory: ''
    install -Dm644 "${directory}/opentern.desktop" "$out/share/applications/opentern.desktop"
    substituteInPlace "$out/share/applications/opentern.desktop" \
      --replace-fail 'Exec=opentern' "Exec=$out/bin/opentern"

    install -Dm644 -t "$out/share/pixmaps" "${directory}"/opentern{,-16,-24}.svg
  '';
  installLicenses = directory: name: ''
    install -Dm644 -t "$out/share/licenses/${name}" "${directory}"/{LICENSE,THIRD-PARTY-LICENSES.txt}
  '';
  common = {
    pname = "opentern";
    postFixup = ''
      wrapProgram "$out/bin/opentern" \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath guiLibraries}:/run/opengl-driver/lib"
    '';
    meta = {
      description = "Open-source TradingView alternative";
      homepage = "https://github.com/ahaan-shah/opentern";
      license = lib.licenses.mit;
      platforms = systems;
      mainProgram = "opentern";
    };
  };
  sourceVersion =
    src: channel:
    let
      upstreamVersion = (lib.importTOML "${src}/Cargo.toml").workspace.package.version;
      date = lib.substring 0 8 src.lastModifiedDate;
    in
    "${upstreamVersion}-${channel}-${date}-${src.shortRev}";
  opentern-unstable = pkgs.rustPlatform.buildRustPackage (
    finalAttrs:
    common
    // {
      pname = "opentern-unstable";
      version = sourceVersion finalAttrs.src "unstable";
      src = opentern-src;
      cargoLock.lockFile = "${finalAttrs.src}/Cargo.lock";
      cargoBuildFlags = [
        "-p"
        "opentern"
      ];
      doCheck = false;
      env = {
        CARGO_PROFILE_RELEASE_LTO = "thin";
        CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "16";
      };
      nativeBuildInputs = with pkgs; [
        makeWrapper
        pkg-config
      ];
      buildInputs = [
        pkgs.dbus
        pkgs.sqlite
      ]
      ++ guiLibraries;

      postInstall = installDesktopFiles "packaging/linux" + installLicenses "." "opentern";
    }
  );
in
{
  opentern = pkgs.stdenv.mkDerivation (
    common
    // {
      version = lib.removePrefix "v" release.tag;
      src = pkgs.fetchurl {
        url = "https://github.com/ahaan-shah/opentern/releases/download/${release.tag}/${asset}.tar.gz";
        hash = release.hashes.${system};
      };
      nativeBuildInputs = with pkgs; [
        autoPatchelfHook
        makeWrapper
      ];
      buildInputs = [ pkgs.stdenv.cc.cc.lib ] ++ guiLibraries;
      dontBuild = true;
      dontStrip = true;

      installPhase = ''
        runHook preInstall

        install -Dm755 opentern "$out/bin/opentern"
        ${installDesktopFiles "."}
        ${installLicenses "." "opentern"}

        runHook postInstall
      '';
    }
  );

  inherit opentern-unstable;

  opentern-dev = opentern-unstable.overrideAttrs (finalAttrs: {
    __intentionallyOverridingVersion = true;
    pname = "opentern-dev";
    version = sourceVersion finalAttrs.src "dev";

    postInstall = ''
      install -d "$out/libexec"
      mv "$out/bin/opentern" "$out/libexec/opentern-dev"

      desktopFile="$out/share/applications/opentern-dev.desktop"
      install -Dm644 packaging/linux/opentern.desktop "$desktopFile"
      substituteInPlace "$desktopFile" \
        --replace-fail 'Name=Opentern' 'Name=Opentern Dev' \
        --replace-fail 'Exec=opentern' "Exec=$out/bin/opentern-dev" \
        --replace-fail 'Icon=opentern' 'Icon=opentern-dev' \
        --replace-fail 'StartupWMClass=opentern' 'StartupWMClass=opentern-dev'
      sed -i 's/^Comment=.*/Comment=Development build of Opentern (${opentern-src.shortRev})/' "$desktopFile"

      installDevIcon() {
        local source="$1"
        local directory="$out/share/icons/hicolor/$2/apps"
        install -d "$directory"
        sed -e 's/#22B56C/#226CB5/gI' -e 's/#07834A/#074A83/gI' \
          -e 's/#034D2B/#032B4D/gI' -e 's/#02200F/#020F20/gI' \
          "$source" > "$directory/opentern-dev.svg"
      }

      installDevIcon packaging/linux/opentern.svg scalable
      installDevIcon packaging/linux/opentern.svg 512x512
      installDevIcon packaging/linux/opentern-16.svg 16x16
      installDevIcon packaging/linux/opentern-24.svg 24x24
      ${installLicenses "." "opentern-dev"}
    '';

    # Opentern detects Dev mode from the name of the executable on disk.
    postFixup = ''
      makeWrapper "$out/libexec/opentern-dev" "$out/bin/opentern-dev" \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath guiLibraries}:/run/opengl-driver/lib"
    '';

    meta = common.meta // {
      description = "Development build of Opentern";
      mainProgram = "opentern-dev";
    };
  });
}
