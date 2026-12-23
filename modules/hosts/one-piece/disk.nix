# Disk layout for one-piece (disko)
#
# Describes the SSD this host is installed on. Nothing here takes effect until
# the host imports it, which it deliberately does not do yet: disko sets
# `fileSystems` at normal priority and collides with the ext4 UUIDs still
# declared in one-piece-hardware. Both changes land together, on the new
# machine, in one commit:
#
#   1. one-piece/default.nix: add inputs.disko.nixosModules.disko (Layer 1) and
#      inputs.self.modules.nixos.one-piece-disk (Layer 8).
#   2. one-piece/hardware.nix: delete the fileSystems."/" and fileSystems."/boot"
#      blocks. disko owns every mount; swapDevices = [ ] can stay.
#
# `disko-install` reads the layout off config.disko.devices of the NixOS
# configuration (install-cli.nix), not off a standalone flake attribute, so
# skipping step 1 fails at eval before the disk is touched. It also resolves
# the flake through `nix flake metadata`, whose store copy excludes untracked
# files, so `git add` anything edited on the installer before running it.
_:

let
  # Named rather than repeated per subvolume: one place to change, and any
  # subvolume that needs different options stands out against it.
  btrfsMountOptions = [
    "compress=zstd"
    "noatime"
  ];
in
{
  flake.modules.nixos.one-piece-disk = _: {
    disko.devices.disk.main = {
      type = "disk";
      # Placeholder. `disko-install --disk main /dev/<dev>` overrides this from
      # the command line, so the value below is never used as-is. Kept as a
      # by-id path rather than /dev/nvme0n1 so a stale value fails
      # loudly on a later destroy run instead of acting on whatever enumerated
      # first. disko-install itself throws "No device passed for disk main" if
      # --disk is omitted, so it never reads the placeholder at all.
      device = "/dev/disk/by-id/nvme-REPLACE_ME";

      content = {
        type = "gpt";
        partitions = {
          # 1G matches the ESP already in use on this machine: enough headroom
          # for several kernel generations plus firmware updates.
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };

          luks = {
            size = "100%";
            content = {
              type = "luks";
              name = "crypted";
              # No keyFile and no passwordFile, so disko's askPassword defaults
              # to true and prompts for the passphrase during install. A key
              # file would bake a secret into the store and change the boot UX.
              # cryptsetup 2.x formats LUKS2 by default.
              settings = {
                # Pass TRIM through dm-crypt so NVMe discard still reaches the
                # SSD. Leaks the fraction of blocks in use; acceptable here.
                allowDiscards = true;
              };

              content = {
                type = "btrfs";
                # Store and logs get their own subvolumes so a snapshot of "/"
                # does not drag them along. Note /var/lib stays inside "@", so VM
                # images and container state are still captured by such a
                # snapshot. /nix and /var/log are both in
                # nixpkgs' pathsNeededForBoot, so stage 1 mounts them without
                # any neededForBoot of ours.
                subvolumes = {
                  "@" = {
                    mountpoint = "/";
                    mountOptions = btrfsMountOptions;
                  };
                  "@home" = {
                    mountpoint = "/home";
                    mountOptions = btrfsMountOptions;
                  };
                  "@nix" = {
                    mountpoint = "/nix";
                    mountOptions = btrfsMountOptions;
                  };
                  "@log" = {
                    mountpoint = "/var/log";
                    mountOptions = btrfsMountOptions;
                  };
                  "@snap" = {
                    mountpoint = "/.snapshots";
                    mountOptions = btrfsMountOptions;
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
