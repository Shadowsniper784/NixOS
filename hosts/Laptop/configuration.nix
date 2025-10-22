{
  pkgs,
  videoDriver,
  hostname,
  browser,
  editor,
  terminal,
  inputs,
  terminalFileManager,
  username,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/hardware/video/intel.nix # Enable gpu drivers defined in flake.nix
    ../../modules/hardware/drives

    ../common.nix
    ../../modules/scripts

    ../../modules/desktop/hyprland # Enable hyprland window manager
    # ../../modules/desktop/i3-gaps # Enable i3 window manager

    ../../modules/programs/games
    ../../modules/programs/browser/${browser} # Set browser defined in flake.nix
    ../../modules/programs/browser/floorp # Set browser defined in flake.nix
    ../../modules/programs/browser/zen # Set browser defined in flake.nix
    ../../modules/programs/terminal/${terminal} # Set terminal defined in flake.nix
    ../../modules/programs/editor/${editor} # Set editor defined in flake.nix
    ../../modules/programs/editor/nixvim
    ../../modules/programs/cli/${terminalFileManager} # Set file-manager defined in flake.nix
    ../../modules/programs/cli/starship
    ../../modules/programs/cli/tmux
    ../../modules/programs/cli/direnv
    ../../modules/programs/cli/lazygit
    ../../modules/programs/cli/cava
    ../../modules/programs/cli/btop
    ../../modules/programs/shell/bash
    ../../modules/programs/shell/zsh
    ../../modules/programs/media/discord
    ../../modules/programs/media/spicetify
    ../../modules/programs/media/spotify-player
    # ../../modules/programs/media/youtube-music
    # ../../modules/programs/media/thunderbird
    # ../../modules/programs/media/obs-studio
    ../../modules/programs/media/mpv
    ../../modules/programs/misc/flatpak
    ../../modules/programs/misc/tlp
    ../../modules/programs/misc/thunar
    ../../modules/programs/misc/lact # GPU fan, clock and power configuration
    # ../../modules/programs/misc/nix-ld
    ../../modules/programs/misc/virt-manager
    ../../modules/programs/misc/wireshark
  ];

  # Home-manager config
  home-manager.sharedModules = [
    (_: {
      home.packages = with pkgs; [
        # krita
        github-desktop
        protonvpn-gui
        # gimp
        obsidian
      ];
    })
  ];

  # Define system packages here
  environment.systemPackages = with pkgs; [
    fish
  ];

  networking.hostName = hostname; # Set hostname defined in flake.nix

  # Fingerprint scanner configuration
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTR{idVendor}=="27c6", ATTR{idProduct}=="532d", MODE="0666"
  '';

  systemd.services.fprintd = {
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "simple";
  };

  services.fprintd = {
    enable = true;
    package = (
      pkgs.fprintd.override {
        libfprint = inputs.libfprint-compiled.packages.${pkgs.system}.libfprint;
      }
    );
  };

  security.pam.services.login.fprintAuth = false;

  # Cooling management
  services.thermald.enable = true;

  boot.loader = {
    limine = {
      enable = true;
      efiSupport = true;
      biosDevice = "nodev";
    };
  };
  boot.loader.efi.canTouchEfiVariables = true; # Enable if using UEFI

  boot.kernelPackages = pkgs.linuxPackages_latest; # _latest, _zen, _xanmod_latest, _hardened, _rt, _OTHER_CHANNEL, etc.

  # Stream my media to my devices via the network
  services.syncthing = {
    enable = true;
    openDefaultPorts = true;
    user = "${username}";
    dataDir = "/home/${username}"; # default location for new folders
    configDir = "/home/${username}/.config/syncthing";
  };
}
