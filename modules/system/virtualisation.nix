# Virtualisation and container configuration
_:

{
  flake.modules.nixos.virtualisation =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.features.virtualisation;
    in
    {
      options.features.virtualisation.enable = lib.mkEnableOption "virtualisation support";

      config = lib.mkIf cfg.enable {
        # ════════════════════════════════════════════════════════════════════
        # Container support
        # ════════════════════════════════════════════════════════════════════
        virtualisation = {
          containers.enable = true;
          podman = {
            enable = true;

            # Create a `docker` alias for podman, to use it as a drop-in replacement
            dockerCompat = true;

            # Required for containers under podman-compose to be able to talk to each other
            defaultNetwork.settings.dns_enabled = true;

            dockerSocket.enable = true;
          };
          oci-containers.backend = "podman";

          # ════════════════════════════════════════════════════════════════════
          # QEMU/KVM support for Windows VMs
          # ════════════════════════════════════════════════════════════════════
          libvirtd = {
            enable = true;

            # QEMU configuration
            qemu = {
              package = pkgs.qemu_kvm; # KVM-optimized QEMU
              runAsRoot = false; # Run as user for better security

              # Enable TPM emulation (required for Windows 11)
              swtpm.enable = true;
            };

            # VM lifecycle management
            onBoot = "ignore"; # Don't auto-start VMs on boot
            onShutdown = "shutdown"; # Gracefully shutdown VMs
          };

          # Enable SPICE USB redirection (for better USB device passthrough)
          spiceUSBRedirection.enable = true;
        };

        # The libvirtd module wires up virtchd (cloud-hypervisor driver)
        # unconditionally, which pulls in an insecure cloud-hypervisor
        # (GHSA-v7p5-939x-236r). Only the QEMU driver is used here.
        systemd.services.virtchd.path = lib.mkForce [ ];

        # Enable dconf (required by virt-manager)
        programs.dconf.enable = true;

        # Install virtualization tools
        environment.systemPackages = [
          pkgs.virt-manager # GUI for managing VMs
          pkgs.virt-viewer # Lightweight VM viewer
          pkgs.spice # Remote display protocol
          pkgs.spice-gtk # SPICE client GTK
          pkgs.spice-protocol # SPICE protocol headers
          pkgs.virtio-win # Windows VirtIO drivers ISO
          pkgs.win-spice # Windows SPICE guest tools
          pkgs.qemu_kvm # Expose qemu-* commands to users (also used by libvirtd)
          pkgs.OVMF # UEFI firmware for VMs
          pkgs.swtpm # TPM emulator
        ];

        # Note: libvirtd automatically configures firewall rules for default network (virbr0)
      };
    };
}
