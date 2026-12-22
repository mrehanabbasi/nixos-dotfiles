# Brave browser
_:

{
  flake.modules.nixos.brave =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.features.brave;

      # nixpkgs' wrapper hardcodes --enable-features (make-brave.nix) and
      # commandLineArgs is appended after it. Chromium keeps only the last
      # occurrence of a switch, so anything we pass must re-list the wrapper's
      # features or VA-API decoding silently breaks. Keep in sync with
      # make-brave.nix `enableFeatures`.
      wrapperFeatures = [
        "AcceleratedVideoDecodeLinuxGL"
        "AcceleratedVideoEncoder"
        # Wayland-only, inert under X11; the wrapper adds it conditionally.
        "WaylandWindowDecorations"
      ];

      enabledFeatures = wrapperFeatures ++ lib.optional cfg.parallelDownloading "ParallelDownloading";

      # Enterprise policies, not chrome://flags: flag ids do not map 1:1 onto
      # Chromium feature names (several Brave AI flags have no reachable
      # feature name), while these policy keys are stable and documented.
      # Note they remove the features outright and grey out their settings UI.
      policies =
        lib.optionalAttrs cfg.disableAiChat { BraveAIChatEnabled = false; }
        // lib.optionalAttrs cfg.disableRewards { BraveRewardsDisabled = true; }
        // lib.optionalAttrs cfg.disableWallet { BraveWalletDisabled = true; };
    in
    {
      options.features.brave = {
        enable = lib.mkEnableOption "Brave browser";

        disableAiChat = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Disable Leo AI chat and its surrounding UI entry points.";
        };

        disableRewards = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Disable Brave Rewards, including creator detection.";
        };

        disableWallet = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Disable Brave Wallet and its per-chain integrations.";
        };

        parallelDownloading = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Split downloads into parallel sub-requests.";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          (pkgs.brave.override {
            commandLineArgs = "--enable-features=${lib.concatStringsSep "," enabledFeatures}";
          })
        ];

        environment.etc."brave/policies/managed/features.json" = lib.mkIf (policies != { }) {
          text = builtins.toJSON policies;
        };
      };
    };
}
