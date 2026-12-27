{
  description = "Stable, unstable, and Dev Opentern packages for Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    opentern-src = {
      url = "github:ahaan-shah/opentern/main";
      flake = false;
    };
  };

  outputs =
    { nixpkgs, opentern-src, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      overlay =
        final: _:
        import ./packages.nix {
          pkgs = final;
          inherit opentern-src systems;
        };
    in
    {
      overlays.default = overlay;

      packages = nixpkgs.lib.genAttrs systems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ overlay ];
          };
        in
        {
          inherit (pkgs) opentern opentern-unstable opentern-dev;
          default = pkgs.opentern;
        }
      );
    };
}
