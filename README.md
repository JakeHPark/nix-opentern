# Opentern for Nix

This flake packages [Opentern](https://github.com/ahaan-shah/opentern) for
`x86_64-linux` and `aarch64-linux`. Thanks to [weissmall](https://github.com/weissmall/opentern-flake/blob/main/flake.nix) for the original derivation.

- `opentern` installs the official binaries from the latest stable GitHub release.
- `opentern-unstable` builds the regular Opentern app from the pinned commit on
  upstream's `main` branch. It uses the same command, launcher, workspace, and
  saved API keys as the stable package.
- `opentern-dev` builds **Opentern Dev** from the pinned commit on upstream's
  `main` branch. It has a separate command, app-menu entry, workspace
  (`~/.local/share/opentern-dev` by default), configuration, and saved API keys.
  It has no in-app updates. Update your flake input to get a newer Dev build.

Note that if the workspace format is updated in the latest unstable build and you revert to regular `opentern`, it won't be able to open that workspace until the next release is out. `opentern-dev` is suggested for most people, or you could make an export first (Settings → Export and import) before trying `opentern-unstable`.

Run a package directly:

```sh
nix run github:JakeHPark/nix-opentern
nix run github:JakeHPark/nix-opentern#opentern-unstable
nix run github:JakeHPark/nix-opentern#opentern-dev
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
  environment.systemPackages = [
    pkgs.opentern
    pkgs.opentern-dev
  ];
}
```

Choose either `pkgs.opentern` or `pkgs.opentern-unstable` for the regular app.
You can install `pkgs.opentern-dev` alongside either one.

## Updates

GitHub Actions checks for a new release and a new commit on `main` every
30 minutes and commits changes to `release.json` and `flake.lock`. Unstable
and Dev use the same commit pin. The workflow also supports manual dispatch.

To refresh the pins locally:

```sh
python3 scripts/update-release.py
nix flake update opentern-src
```

## License

The flake and update tooling are licensed under the [MIT License](LICENSE).
The packaged application and bundled dependencies are covered by their upstream licenses.
