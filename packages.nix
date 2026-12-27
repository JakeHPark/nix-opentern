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
  installLicenses = directory: ''
    install -Dm644 -t "$out/share/licenses/opentern" "${directory}"/{LICENSE,THIRD-PARTY-LICENSES.txt}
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
        ${installLicenses "."}

        runHook postInstall
      '';
    }
  );

  opentern-unstable = pkgs.rustPlatform.buildRustPackage (
    finalAttrs:
    let
      upstreamVersion = (lib.importTOML "${finalAttrs.src}/Cargo.toml").workspace.package.version;
    in
    common
    // {
      version = "${upstreamVersion}-unstable-${
        lib.substring 0 8 opentern-src.lastModifiedDate
      }-${opentern-src.shortRev}";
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
      buildInputs = [ pkgs.dbus ] ++ guiLibraries;

      postInstall = installDesktopFiles "packaging/linux" + installLicenses ".";
    }
  );
}
