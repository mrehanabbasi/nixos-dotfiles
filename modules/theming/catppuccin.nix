# Catppuccin theming - NixOS and Home Manager
# DMS handles GTK/Qt theming via Matugen; this module provides cursor and base settings
_:

{
  flake.modules.nixos.catppuccin =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.features.catppuccin;
    in
    {
      options.features.catppuccin.enable = lib.mkEnableOption "Catppuccin theme";

      config = lib.mkIf cfg.enable {
        # Cursor theme (DMS handles GTK/Qt theming, but cursor is set system-wide)
        environment.systemPackages = with pkgs; [
          catppuccin-cursors.mochaBlue
        ];

        # catppuccin/nix will flip to auto-enrolling every port via `autoEnable`, with
        # `enable` becoming the global on/off switch. Pinning both keeps the current
        # behaviour: ports are opted into one by one, nothing enrolls itself.
        catppuccin = {
          enable = true;
          autoEnable = false;
        };

        catppuccin.gtk.icon.enable = false;
      };
    };

  flake.modules.homeManager.catppuccin =
    { lib, config, ... }:
    let
      cfg = config.features.catppuccin;
    in
    {
      options.features.catppuccin.enable = lib.mkEnableOption "Catppuccin theme";

      config = lib.mkIf cfg.enable {
        # Base catppuccin settings for accent/flavor (DMS uses these for Matugen)
        catppuccin = {
          accent = "blue";
          flavor = "mocha";

          # See the NixOS half of this module: pin both so the upcoming
          # autoEnable default flip does not enroll every port.
          enable = true;
          autoEnable = false;
        };

        # Catppuccin cursor theme (DMS handles GTK/Qt, but cursor needs explicit config)
        catppuccin.cursors.enable = true;

        # Pointer cursor with GTK integration
        home.pointerCursor = {
          enable = true;
          gtk.enable = true;
        };
      };
    };
}
