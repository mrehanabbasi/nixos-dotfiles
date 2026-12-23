# DankMaterialShell - Quickshell-based desktop shell for Hyprland
# Replaces: waybar, swaync, hypridle, hyprlock, gtk theming
{ inputs, ... }:

let
  # Every lock screen / greeter widget instance carries these; one screen here,
  # and a synced position keeps the layout identical if that ever changes.
  lockWidgetCommon = {
    displayPreferences = [ "all" ];
    syncPositionAcrossScreens = true;
  };
in

{
  flake.modules.homeManager.dank-material-shell =
    {
      config,
      lib,
      pkgs,
      osConfig ? null,
      ...
    }:
    let
      cfg = config.features."dank-material-shell";
      hasBattery = cfg.formFactor == "laptop";

      # Machine facts from the NixOS side (see modules/system/host.nix). Absent
      # under standalone Home Manager, where the option default takes over.
      host = if osConfig == null then { } else osConfig.host or { };
    in
    {
      imports = [
        inputs.dms.homeModules.dank-material-shell
        inputs.dms-plugin-registry.homeModules.default
      ];

      options.features."dank-material-shell" = {
        enable = lib.mkEnableOption "DankMaterialShell desktop shell";

        formFactor = lib.mkOption {
          type = lib.types.enum [
            "desktop"
            "laptop"
          ];
          default = host.formFactor or "desktop";
          defaultText = lib.literalExpression "osConfig.host.formFactor";
          description = ''
            Whether this machine runs on a battery. Laptops get the battery bar
            widget, the low/critical alert thresholds, and the separate
            on-battery idle timeouts; desktops get none of those, since a
            battery readout there is dead UI and the on-battery timeouts never
            fire anyway.

            Follows the host's declared form factor by default.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        programs.dank-material-shell = {
          enable = true;

          # Systemd integration
          systemd = {
            enable = true;
            restartIfChanged = true;
          };

          # Feature toggles
          enableSystemMonitoring = true;
          enableVPN = true;
          enableDynamicTheming = true; # Enable Matugen for Catppuccin theming
          enableAudioWavelength = true; # Audio visualizer (replaces cava)
          enableCalendarEvents = true;
          enableClipboardPaste = true;

          # Main settings
          settings = {
            # Theme - Catppuccin Mocha Blue (via Matugen)
            currentThemeName = "custom";
            currentThemeCategory = "registry";
            customThemeFile = "${config.xdg.configHome}/DankMaterialShell/themes/catppuccin/theme.json";
            registryThemeVariants = {
              catppuccin = {
                dark = {
                  flavor = "mocha";
                  accent = "blue";
                };
              };
            };

            # Matugen settings for Catppuccin Mocha Blue
            matugenScheme = "scheme-tonal-spot";
            runDmsMatugenTemplates = true;
            runUserMatugenTemplates = true;

            # Enable DMS theming for GTK/Qt (Catppuccin Mocha Blue)
            # GTK/Qt theming has no toggle of its own any more: the matugen
            # templates that write the themes (matugenTemplateGtk, *Qt5ct,
            # *Qt6ct, *Kcolorscheme, *Qtengine) are each enabled by default.
            syncModeWithPortal = true; # Sync dark mode with XDG portal

            # Font
            fontFamily = "JetBrainsMono Nerd Font";
            monoFontFamily = "JetBrainsMono Nerd Font";
            fontWeight = 400;
            fontScale = 1.0;

            # Which widgets the bar shows is the barConfigs widget lists below;
            # the old global show* flags no longer have a consumer. Per-widget
            # options (launcherLogoMode, showWorkspaceIndex, ...) live on the
            # widget entry itself, also below.

            # Clock and date settings
            clockFormat = "12h";
            showSeconds = false;
            padHours12Hour = true;
            clockDateFormat = "ddd d MMM yyyy";
            lockDateFormat = "ddd d MMM yyyy";

            # Hyprland layout overrides (match current settings)
            hyprlandLayoutGapsOverride = 2; # gaps_in
            hyprlandLayoutRadiusOverride = 4; # rounding
            hyprlandLayoutBorderSize = 1; # border_size

            # Visual effects
            # Corner radius is a mode plus a value now: "fixed" pins every
            # surface to fixedRadius instead of scaling the Material shape set.
            radiusMode = "fixed";
            fixedRadius = 8;
            popupTransparency = 1.0;
            blurEnabled = true;
            m3ElevationEnabled = true;
            enableRippleEffects = true;

            # Power management (matching hypridle)
            acMonitorTimeout = 600; # 10 min DPMS on AC
            acLockTimeout = 300; # 5 min lock on AC
            acSuspendTimeout = 0; # No suspend on AC

            lockBeforeSuspend = true;
            loginctlLockIntegration = true;
            fadeToLockEnabled = true;
            fadeToDpmsEnabled = true;

            # Notifications (matching swaync)
            notificationOverlayEnabled = true; # Enable toast popups (disabled by default)
            notificationTimeoutNormal = 5000;
            notificationTimeoutLow = 3000;
            notificationTimeoutCritical = 0;
            notificationHistoryEnabled = true;
            notificationHistoryMaxCount = 50;
            notificationPopupPosition = 0; # Top-right

            # Lock screen. The screen is a free-form widget layer now, so what
            # it shows is this instance list rather than the old lockScreenShow*
            # flags; positions come from the stock layout until something is
            # dragged. Omitted config keys fall back to upstream defaults.
            # Blur is a 0-100 strength scaled against a 32px radius, so 10 keeps
            # the wallpaper readable where the stock 80 smears it flat.
            lockScreenBlurStrength = 10;
            lockScreenWallpaperPath = "${./lock.png}";
            lockScreenWallpaperFillMode = "Fill";
            lockScreenWidgetInstances = [
              {
                id = "lock_clock";
                widgetType = "desktopClock";
                enabled = true;
                config = lockWidgetCommon;
              }
              {
                id = "lock_date";
                widgetType = "lockDate";
                enabled = true; # off by default upstream
                config = lockWidgetCommon;
              }
              {
                id = "lock_auth";
                widgetType = "lockAuth";
                enabled = true;
                config = lockWidgetCommon // {
                  profileVisibility = "never";
                  passwordVisibility = "always";
                };
              }
              {
                id = "lock_notifications";
                widgetType = "lockNotifications";
                enabled = true;
                config = lockWidgetCommon;
              }
              {
                id = "lock_status";
                widgetType = "lockStatus";
                enabled = true;
                config = lockWidgetCommon // {
                  showMediaPlayer = true;
                };
              }
              {
                id = "lock_power";
                widgetType = "lockPower";
                enabled = true; # off by default upstream
                config = lockWidgetCommon;
              }
            ];

            # Launcher
            sortAppsAlphabetically = false;

            # Audio
            audioVisualizerEnabled = true;

            # OSD
            osdVolumeEnabled = true;
            osdBrightnessEnabled = true;
            osdCapsLockEnabled = true;
            osdMicMuteEnabled = true;

            # Power menu actions
            powerActionConfirm = true;
            customPowerActionLogout = "pkill -TERM brave; hyprctl dispatch exit";
            customPowerActionReboot = "pkill -TERM brave; systemctl reboot";
            customPowerActionPowerOff = "pkill -TERM brave; systemctl poweroff";

            # Wallpaper (replaces hyprpaper). Only the fill mode is a setting;
            # the path itself is session state - see `session` below.
            wallpaperFillMode = "Fill";

            # Bar config
            barConfigs = [
              {
                id = "default";
                name = "Main Bar";
                enabled = true;
                position = 0;
                screenPreferences = [ "all" ];
                showOnLastDisplay = true;
                leftWidgets = [
                  # Widget options sit on the widget entry; the matching global
                  # settings (launcherLogoMode, showWorkspaceIndex, ...) were
                  # removed upstream.
                  {
                    id = "launcherButton";
                    enabled = true;
                    launcherLogoMode = "os";
                  }
                  {
                    id = "workspaceSwitcher";
                    enabled = true;
                    showWorkspaceIndex = true;
                    workspaceFollowFocus = true;
                    showOccupiedWorkspacesOnly = false;
                  }
                  "focusedWindow"
                ];
                centerWidgets = [
                  "music"
                  {
                    id = "clock";
                    enabled = true;
                    clockCompactMode = false;
                  }
                  "weather"
                ];
                rightWidgets = [
                  "idleInhibitor"
                  "systemTray"
                  {
                    id = "dankKDEConnect";
                    enabled = true;
                  }
                  "clipboard"
                  "cpuUsage"
                  "memUsage"
                ]
                ++ lib.optional hasBattery "battery"
                ++ [
                  "controlCenterButton"
                  "notificationButton"
                  # Native power menu widget. The sessionPower plugin was
                  # dropped from the registry; DMS ships powerMenuButton now.
                  {
                    id = "powerMenuButton";
                    enabled = true;
                  }
                ];
                noBackground = false; # Background for widgets
              }
            ];

            # Dock. Upstream ships one enabled at the bottom edge by default
            # (dockConfigs defaults to a single "dock" entry); the bar's
            # launcherButton already covers it, so keep the instance but switch
            # it off rather than dropping the list - an empty list leaves the
            # settings tab with no dock to re-enable.
            dockConfigs = [
              {
                id = "dock";
                name = "Dock";
                enabled = false;
              }
            ];
          }
          // lib.optionalAttrs hasBattery {
            # Battery-only power management. On a desktop these never fire, and
            # the alert thresholds have nothing to read.
            batteryMonitorTimeout = 420; # 7 min DPMS on battery
            batteryLockTimeout = 180; # 3 min lock on battery
            batterySuspendTimeout = 600; # 10 min suspend on battery

            # Battery alerts are built into DMS now (the dankBatteryAlerts
            # plugin was dropped from the registry).
            batteryLowThreshold = 30;
            batteryCriticalThreshold = 15;
          };

          # Session state (~/.local/state/dms/session.json). The wallpaper path
          # lives here rather than in settings.json; DMS rewrites this file
          # itself, so keep it to values that should not drift.
          session = {
            wallpaperPath = "${./wallpaper.png}";
          };

          # Clipboard settings
          clipboardSettings = {
            maxHistory = 25;
            maxEntrySize = 5242880;
            autoClearDays = 1;
            clearAtStartup = false;
          };

          # Plugins
          plugins = {
            mediaPlayer = {
              enable = true;
              settings = {
                preferredSource = "auto";
              };
            };

            # dankBitwarden - Password manager integration
            # Trigger: [ (default) - launches Bitwarden search in DMS launcher
            # Uses rbw backend (configured below)
            dankBitwarden = {
              enable = true;
              settings = {
                # Trigger key to open Bitwarden search (default: "[")
                triggerKey = "[";
              };
            };

            # calculator - Calculator in DMS launcher (replaces rofi-calc)
            calculator = {
              enable = true;
            };

            dankKDEConnect = {
              enable = true;
            };

            webSearch = {
              enable = true;
            };

            # The voxtypeActivityOverlay plugin is configured by the voxtype module.
          };
        };

        # Qt theming, wired to DMS's own matugen output.
        #
        # DMS's "Apply Qt colors" button points color_scheme_path at
        # ~/.local/share/color-schemes/DankMatugen.colors, but that is the KDE
        # kcolorscheme format ([Colors:Window] BackgroundNormal=30,30,46) and
        # qtct cannot parse it - it wants [ColorScheme] active_colors=#rrggbb,...
        # which is the separate file its matugen template writes under
        # qtNct/colors/matugen.conf. Pointed at the KDE file, qt6ct loads but
        # silently keeps its stock palette (measured: Window #efefef, i.e. the
        # same as no platform theme at all); pointed at the file below it
        # yields exact Catppuccin Mocha (#1e1e2e / #cdd6f4, accent #89b4fa).
        #
        # Hence these configs are managed here rather than left to DMS. The
        # trade-off is that DMS's one-shot button can no longer rewrite them
        # (store symlink) and the qtct GUIs cannot persist their own settings -
        # both acceptable, since what the button writes is the broken path.
        qt = {
          enable = true;
          platformTheme.name = "qtct";
          # Harmless alongside a custom palette (verified), and pins the style
          # for apps that would otherwise inherit something palette-hostile.
          style.name = "Fusion";
          qt5ctSettings.Appearance = {
            icon_theme = "Papirus-Dark";
            custom_palette = true;
            color_scheme_path = "${config.xdg.configHome}/qt5ct/colors/matugen.conf";
          };
          qt6ctSettings.Appearance = {
            icon_theme = "Papirus-Dark";
            custom_palette = true;
            color_scheme_path = "${config.xdg.configHome}/qt6ct/colors/matugen.conf";
          };
        };

        # The qtct platform theme hardcodes QT_QPA_PLATFORMTHEME=qt5ct, which
        # every Qt6 app would read as a plugin name that only exists for Qt5.
        # Qt has no per-version variant of this variable (QT_QPA_PLATFORMTHEME_QT6
        # is read by nothing in the qtbase closure, nor mapped by the nixpkgs Qt
        # wrapper), so the value has to name one version: Qt6, matching every Qt
        # GUI here. Keep it in step with the hl.env() line in hyprland.lua.
        home.sessionVariables.QT_QPA_PLATFORMTHEME = lib.mkForce "qt6ct";

        # GTK theming - adw-gtk3 is required for Matugen to theme GTK3 apps like Thunar
        gtk = {
          enable = true;

          theme = {
            name = "adw-gtk3-dark";
            package = pkgs.adw-gtk3;
          };

          iconTheme = {
            name = "Papirus-Dark";
            package = pkgs.papirus-icon-theme;
          };
        };

        # dconf settings for GTK apps that read from dconf
        dconf.settings = {
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            gtk-theme = "adw-gtk3-dark";
            icon-theme = "Papirus-Dark";
          };
        };

        # GTK4 theming - import DMS-generated colors for libadwaita apps (pavucontrol, etc.)
        xdg.configFile."gtk-4.0/gtk.css".text = ''
          @import url("dank-colors.css");
        '';

        # Restart DMS only when its config changes
        # Uses a hash marker to track config changes across rebuilds
        home.activation.restartDms =
          let
            dmsConfig = config.programs.dank-material-shell;
            # Hash all DMS config options that would require a restart
            configHash = builtins.hashString "sha256" (
              builtins.toJSON {
                inherit (dmsConfig) settings plugins clipboardSettings;
                # Include feature flags
                inherit (dmsConfig) enableVPN;
                inherit (dmsConfig) enableDynamicTheming;
                inherit (dmsConfig) enableAudioWavelength;
                inherit (dmsConfig) enableCalendarEvents;
                inherit (dmsConfig) enableClipboardPaste;
                inherit (dmsConfig) enableSystemMonitoring;
              }
            );
            markerDir = "${config.xdg.stateHome}/dms-activation";
            markerFile = "${markerDir}/config-hash";
          in
          lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            mkdir -p "${markerDir}"
            if ${pkgs.systemd}/bin/systemctl --user is-active --quiet dms.service; then
              old_hash=$(cat "${markerFile}" 2>/dev/null || echo "")
              if [ "$old_hash" != "${configHash}" ]; then
                # Plugins are loaded through a stable ~/.config path, and every
                # store file carries the same epoch mtime, so Qt's QML disk cache
                # sees "same URL, same timestamp" and serves a stale compile of
                # the previous plugin version. Drop it before restarting.
                rm -rf "${config.xdg.cacheHome}/quickshell/qmlcache"
                ${pkgs.systemd}/bin/systemctl --user restart dms.service
              fi
            fi
            echo "${configHash}" > "${markerFile}"
          '';
      };
    };

  # NixOS module for dms-greeter (replaces SDDM)
  flake.modules.nixos.dms-greeter =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.features."dms-greeter";
    in
    {
      imports = [
        inputs.dank-greeter.nixosModules.default
      ];

      options.features."dms-greeter".enable = lib.mkEnableOption "DMS greeter display manager";

      config = lib.mkIf cfg.enable {
        programs.dms-greeter = {
          enable = true;
          # The greeter ships its QML embedded in the Go binary, so the layout
          # patch has to land on the source tree before postPatch bakes it in.
          package =
            inputs.dank-greeter.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
              (old: {
                postPatch = ''
                  patch -p1 -d quickshell < ${./greeter-left-align.patch}
                ''
                + (old.postPatch or "");
              });
          compositor.name = "hyprland";
          # Skip upstream configFiles: its preStart does `cp $src .` which preserves
          # nix store hash prefix in basename, but greeter expects exact filenames.
          logs.save = true; # Enable logging for debugging
        };

        # greetd's preStart is `set -e` followed by `cd /var/lib/dms-greeter`,
        # and nothing upstream creates that directory - no StateDirectory, no
        # tmpfiles rule. It survives here only because it predates this module;
        # on a fresh install ExecStartPre fails and greetd never starts.
        # Ownership matches what the greeter already runs as, since it writes
        # logs there (logs.save above).
        systemd.tmpfiles.rules = [ "d /var/lib/dms-greeter 0750 greeter greeter -" ];

        # Place settings.json with the exact name the greeter expects.
        # Cleans up stale files left from earlier configFiles experiments.
        systemd.services.greetd.preStart = lib.mkAfter ''
          cd /var/lib/dms-greeter
          # Remove any stale hash-prefixed files (from old configFiles experiments)
          rm -f -- *-session.json *-settings.json *-background.png *-login.png \
            *-greeter_wallpaper_override.jpg greeter_wallpaper_override.jpg
          cp -f ${
            pkgs.writeText "greeter-settings.json" (
              builtins.toJSON {
                # Greeter now reads the lock screen wallpaper keys, not greeterWallpaper*.
                lockScreenWallpaperPath = "${./login.png}";
                lockScreenWallpaperFillMode = "Fill";
                # The greeter renders the same widget layer as the lock screen,
                # so what it shows - and whether the avatar shows with it - is
                # this instance list, not the old lockScreenShow* flags. The
                # left-aligned placement is patched into the greeter package.
                greeterWidgetInstances = [
                  {
                    id = "lock_clock";
                    widgetType = "desktopClock";
                    enabled = true;
                    config = lockWidgetCommon;
                  }
                  {
                    id = "lock_date";
                    widgetType = "lockDate";
                    enabled = true;
                    config = lockWidgetCommon;
                  }
                  {
                    id = "lock_auth";
                    widgetType = "lockAuth";
                    enabled = true;
                    config = lockWidgetCommon // {
                      profileVisibility = "never";
                      passwordVisibility = "always";
                    };
                  }
                  {
                    id = "greeter_session";
                    widgetType = "greeterSession";
                    enabled = true;
                    config = lockWidgetCommon;
                  }
                ];
              }
            )
          } settings.json
          chmod 644 settings.json
          chown greeter: settings.json
        '';

        # Default session
        services.displayManager.defaultSession = "hyprland";

        # Disk management (was in SDDM module)
        services.udisks2.enable = true;
      };
    };
}
