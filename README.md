# Opentern for Nix

This flake packages [Opentern](https://github.com/ahaan-shah/opentern) for
`x86_64-linux` and `aarch64-linux`. Thanks to [weissmall](https://github.com/weissmall/opentern-flake/blob/main/flake.nix) for the original derivation.

- `opentern` installs the official binaries from the latest stable GitHub release.
- `opentern-unstable` builds from the pinned commit on upstream's `main` branch.

Run either package directly:

```sh
nix run github:JakeHPark/nix-opentern
nix run github:JakeHPark/nix-opentern#opentern-unstable
```

## Nixpkgs overlay

Add the input to your flake:

```nix
inputs.nix-opentern = {
  url = "github:JakeHPark/nix-opentern";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Add the overlay to your NixOS configuration, using the input from your flake's
`outputs` arguments:

```nix
{
  nixpkgs.overlays = [ nix-opentern.overlays.default ];
  environment.systemPackages = [ pkgs.opentern ];
}
```

Choose either `pkgs.opentern` or `pkgs.opentern-unstable` in a given profile
since both provide the `opentern` command and desktop entry.

## Updates

GitHub Actions checks both channels every 30 minutes and commits changes to
`release.json` and `flake.lock`. The workflow also supports manual dispatch.

To refresh the pins locally:

```sh
python3 scripts/update-release.py
nix flake update opentern-src
```

## License

The flake and update tooling are licensed under the [MIT License](LICENSE).
The packaged application and bundled dependencies are covered by their upstream licenses.
