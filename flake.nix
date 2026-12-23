{
  description = "NixOS Dendritic Configuration";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Install-time only: one-piece-disk declares the layout, disko-install
    # applies it. No host imports disko.nixosModules.disko, so nothing here
    # touches a running system. Pinned to the release tag rather than
    # `latest`, which is a tag that moves across releases - the CLI is run
    # from this same rev at install time so the two cannot skew.
    disko = {
      url = "github:nix-community/disko/v1.13.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin = {
      url = "github:catppuccin/nix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pia = {
      url = "github:mrehanabbasi/pia.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Note: nix-flatpak doesn't have a nixpkgs input to follow
    nix-flatpak.url = "github:gmodena/nix-flatpak";

    dms = {
      url = "github:duxlabs-dev/dux-shell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Greeter split out of the shell (dms.nixosModules.greeter is now a stub).
    # Upstream has stable-2.x branches, but they have diverged from master (and
    # drop the dux-qt-base input), so this keeps tracking master.
    dank-greeter = {
      url = "github:duxlabs-dev/dux-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dms-plugin-registry = {
      url = "github:duxlabs-dev/dux-plugin-registry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    voxtype = {
      url = "github:peteonrails/voxtype";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Per-game Steam settings (launch options, compat tools) as Nix options.
    # Steam rewrites its own VDF files on exit, so this writes a wrapper script
    # outside Steam and points the launch options field at it once.
    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  # Custom importTree that imports ALL .nix files (not just default.nix)
  # Excludes: flake.nix, _ prefixed files, and files in _ prefixed directories
  outputs =
    inputs:
    let
      inherit (inputs.nixpkgs) lib;

      # Recursively find all .nix files, excluding _ prefixed paths
      findNixFiles =
        dir:
        lib.flatten (
          lib.mapAttrsToList (
            name: type:
            if lib.hasPrefix "_" name then
              [ ] # Skip _ prefixed entries
            else if type == "directory" then
              findNixFiles (dir + "/${name}")
            else if type == "regular" && lib.hasSuffix ".nix" name && name != "flake.nix" then
              [ (dir + "/${name}") ]
            else
              [ ]
          ) (builtins.readDir dir)
        );

      importTree = findNixFiles;
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } { imports = importTree ./modules; };
}
