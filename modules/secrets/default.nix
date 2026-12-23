# SOPS secrets management
_:

{
  flake.modules.nixos.sops =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.features.sops;
    in
    {
      options.features.sops.enable = lib.mkEnableOption "SOPS secrets management";

      config = lib.mkIf cfg.enable {
        environment.systemPackages = with pkgs; [
          sops
          age
        ];

        sops = {
          # The age key lives under /home/rehan, and the new disk layout puts
          # /home on its own btrfs subvolume. /home is not in nixpkgs
          # pathsNeededForBoot, so the activation script - which runs before
          # systemd mounts it - cannot read the key, and secrets would fail on
          # every boot. The systemd unit sets RequiresMountsFor on age.keyFile,
          # so it waits for the mount instead.
          useSystemdActivation = true;

          defaultSopsFile = ./secrets.yaml;
          defaultSopsFormat = "yaml";

          age.keyFile = "${config.users.users.rehan.home}/.config/sops/age/keys.txt";
        };
      };
    };
}
