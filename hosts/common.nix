{
  inputs,
  outputs,
  pkgs,
  username,
  editor,
  browser,
  terminal,
  locale,
  timezone,
  kbdLayout,
  kbdVariant,
  consoleKeymap,
  config,
  self,
  stylix,
  ...
}:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
    inputs.nix-index-database.nixosModules.nix-index
    # inputs.sops-nix.nixosModules.sops
    # ../modules/programs/sops.nix
  ];

  security.pki.certificateFiles = [
    ./www-google-com.pem
    ./www-google-com-chain.pem
  ];

  programs.nix-index-database.comma.enable = true;

  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "networkmanager"
      "wheel"
      "kvm"
      "input"
      "disk"
      "libvirtd"
      "video"
      "audio"
      "docker"
    ];
  };

  stylix.enable = true;

  stylix.image = ../modules/themes/wallpapers/test.jpg;
  stylix.autoEnable = false;

  services.upower.enable = true;

  # Common home-manager options that are shared between all systems.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = { inherit inputs; };
    users.${username} =
      { pkgs, ... }:
      {
        # Let Home Manager install and manage itself.
        programs.home-manager.enable = true;

        # programs.quickshell = {
        #   enable = true;
        #   package = (inputs.caelestia-shell.packages.${pkgs.system}.default.override { withCli = true; });
        #   systemd.enable = true;
        # };

        imports = [
          ../modules/desktop/quickshell
          # {
          #   inherit
          #     pkgs
          #     config
          #     inputs
          #     lib
          #     username
          #     editor
          #     browser
          #     terminal
          #     ;
          # }
        ];

        xdg.enable = true;
        xdg.portal = {
          enable = true;
          extraPortals = with pkgs; [
            xdg-desktop-portal-hyprland
            xdg-desktop-portal-gtk
          ];
          xdgOpenUsePortal = true;
        };

        home = {
          username = username;
          homeDirectory = if pkgs.stdenv.isDarwin then "/Users/${username}" else "/home/${username}";
          stateVersion = "23.11"; # Please read the comment before changing.
          sessionVariables = {
            EDITOR =
              if editor == "vscode" then
                "code --wait"
              else if editor == "neovim" then
                "nvim"
              else if editor == "nixvim" then
                "nvim"
              else if editor == "nvchad" then
                "nvim"
              else if editor == "emacs" then
                "emacs"
              else
                "nano";
            BROWSER = browser;
            TERMINAL = terminal;
            # ABC = config.sops.secrets.example_key.path;
          };
          # programs.

          # Packages that don't require configuration. If you're looking to configure a program see the /modules dir
          packages = with pkgs; [
            # Applications
            #kate
            figma-linux
            (inkscape-with-extensions.override {
              inkscapeExtensions = with inkscape-extensions; [
                inkstitch
                hexmap
              ];
            })

            qtcreator
            (inputs.caelestia-shell.packages.${pkgs.system}.default.override { withCli = true; })
            # Terminal
            fzf
            fd
            git
            gh
            htop
            libjxl
            microfetch
            nix-prefetch-scripts
            ripgrep
            tldr
            unzip
            sops
            age
          ];
        };
      };
  };

  programs.git.enable = true;
  programs.git.config = {
    aliases = {
      ci = "commit";
      co = "checkout";
      s = "status";
    };
    user = {
      name = "Shadowsniper784";
      email = "75751292+Shadowsniper784@users.noreply.github.com";
    };
  };

  # Filesystems support
  boot.supportedFilesystems = [
    "ntfs"
    "exfat"
    "ext4"
    "fat32"
    "btrfs"
  ];
  services.devmon.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;

  # Depends on system
  # services.scx = {
  #   enable = true;
  #   package = pkgs.scx.rustscheds;
  #   scheduler = "scx_lavd"; # https://github.com/sched-ext/scx/blob/main/scheds/rust/README.md
  # };
  virtualisation.docker.enable = true;

  # Bootloader.
  boot = {
    tmp.cleanOnBoot = true;
    plymouth = {
      enable = true;
      # theme = "rings";
      # themePackages = with pkgs; [
      #   (adi1090x-plymouth-themes.override {
      #     selected_themes = [ "rings" ];
      #   })
      # ];
    };
    consoleLogLevel = 3;
    initrd.verbose = false;
    kernelParams = [
      "preempt=full" # lower latency but less throughput
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];

    loader = {
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot";
      timeout = null; # Display bootloader indefinitely until user selects OS

    };
  };

  # Timezone and locale
  time.timeZone = timezone;
  i18n.defaultLocale = locale;
  i18n.extraLocaleSettings = {
    LC_ADDRESS = locale;
    LC_IDENTIFICATION = locale;
    LC_MEASUREMENT = locale;
    LC_MONETARY = locale;
    LC_NAME = locale;
    LC_NUMERIC = locale;
    LC_PAPER = locale;
    LC_TELEPHONE = locale;
    LC_TIME = locale;
  };
  console.keyMap = consoleKeymap; # Configure console keymap
  services.xserver = {
    excludePackages = [ pkgs.xterm ];
    exportConfiguration = true; # Make sure /etc/X11/xkb is populated so localectl works correctly
    xkb = {
      layout = kbdLayout;
      variant = kbdVariant;
    };
  };

  security = {
    polkit.enable = true;
    #sudo.wheelNeedsPassword = false;
  };

  # Enable dconf for home-manager
  programs.dconf.enable = true;

  # Enable bluetooth
  services.blueman.enable = true;
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General.Experimental = true;
  };

  # Enable networking
  networking = {
    # hostName = hostname; # Define your hostname.
    networkmanager.enable = true;
    # wireless.enable = true; # Enables wireless support via wpa_supplicant.
    # Configure network proxy if necessary
    # networking.proxy.default = "http://user:password@proxy:port/";
    # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";
  };

  # Enable sddm login manager
  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      enableHidpi = true;
      package = pkgs.kdePackages.sddm;
      theme = "sddm-astronaut-theme";
      settings.Theme.CursorTheme = "Bibata-Modern-Classic";
      extraPackages = with pkgs; [
        kdePackages.qtmultimedia
        kdePackages.qtsvg
        kdePackages.qtvirtualkeyboard
      ];
    };
  };

  # Setup keyring
  services.gnome.gnome-keyring.enable = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber = {
      enable = true;
      configPackages = [
        (pkgs.writeTextDir "share/wireplumber/wireplumber.conf.d/11-bluetooth-policy.conf" ''
          bluetooth.autoswitch-to-headset-profile = false
        '')
      ];
    };
  };

  services.xserver.enable = true; # Enable the X11 windowing system.

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;

  # Default shell
  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;

  fonts.fontDir.enable = true;
  fonts.packages = with pkgs.nerd-fonts; [
    jetbrains-mono
    fira-code
  ];

  nixpkgs = {
    overlays = builtins.attrValues outputs.overlays;
    config = {
      allowUnfree = true;
      # allowUnfreePredicate = _: true;
    };
  };

  environment.sessionVariables = {
    # These are the defaults, and xdg.enable does set them, but due to load
    # order, they're not set before environment.variables are set, which could
    # cause race conditions.
    XDG_CACHE_HOME = "$HOME/.cache";
    XDG_CONFIG_HOME = "$HOME/.config";
    XDG_DATA_HOME = "$HOME/.local/share";
    XDG_BIN_HOME = "$HOME/.local/bin";

    templates = "${self}/dev-shells";
  };

  environment.systemPackages = with pkgs; [
    killall
    lm_sensors
    gnome-disk-utility
    jq
    bibata-cursors
    sddm-astronaut # Overlayed
    pkgs.kdePackages.qtsvg
    pkgs.kdePackages.qtmultimedia
    pkgs.kdePackages.qtvirtualkeyboard
    pkgs.p3x-onenote
    pkgs.teams-for-linux
    pkgs.libreoffice-still
    pkgs.chromium
    # libsForQt5.qt5.qtgraphicaleffects
    # devenv
    # devbox
    # shellify
    pkgs.nixfmt-rfc-style
    pkgs.nixd
    pkgs.nixdoc
  ];

  environment.variables =
    let
      ca-bundle = "/etc/ssl/certs/ca-bundle.crt";
    in
    {
      CURL_CA_BUNDLE = ca-bundle;
      GIT_SSL_CAINFO = ca-bundle;
      SSL_CERT_FILE = ca-bundle;
      NIX_SSL_CERT_FILE = ca-bundle;
    };

  # Allows for updating firmware via `fwupdmgr`.
  services.fwupd.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  /*
       services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = true;
        AllowUsers = null; # Allows all users by default. Can be [ "user1" "user2" ]
        UseDns = true;
        X11Forwarding = false;
        PermitRootLogin = "prohibit-password"; # "yes", "without-password", "prohibit-password", "forced-commands-only", "no"
      };
    };
  */

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # # SOPS (Secrets OPerationS) configuration
  # sops = {
  #   defaultSopsFile = ../secrets/secrets.yaml;
  #   age.keyFile = "/home/${username}/.config/sops/age/keys.txt";
  #   # Optional: if you want to use ssh keys for age
  #   age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  #   # This will automatically import SSH keys as age keys
  #   age.generateKey = true;
  #   secrets = {
  #     # Define your secrets here, for example:
  #     # example_key = {
  #     #   sopsFile = ../secrets/example.yaml;
  #     #   owner = username;
  #     # };
  #   };
  # };

  programs = {
    nh = {
      enable = true;
      # Automatic garbage collection
      clean = {
        enable = true;
        extraArgs = "--keep-since 7d --keep 3";
      };
      flake = "/home/${username}/NixOS";
    };
  };
  nix = {
    # Nix Package Manager Settings
    settings = {
      auto-optimise-store = true; # May make rebuilds longer but less size
      substituters = [
        "https://cache.nixos.org/"
        "https://nix-community.cachix.org/"
        "https://chaotic-nyx.cachix.org/"
        "https://cachix.cachix.org"
        "https://nix-gaming.cachix.org/"
        "https://hyprland.cachix.org"
        # "https://nixpkgs-wayland.cachix.org"
        # "https://devenv.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "chaotic-nyx.cachix.org-1:HfnXSw4pj95iI/n17rIDy40agHj12WfF+Gqk6SonIT8="
        "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM="
        "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        # "nixpkgs-wayland.cachix.org-1:3lwxaILxMRkVhehr5StQprHdEo4IrE8sRho9R9HOLYA="
        # "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      ];
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      use-xdg-base-directories = false;
      warn-dirty = false;
      keep-outputs = true;
      keep-derivations = true;
    };
    optimise.automatic = true;
    package = pkgs.nixVersions.latest;
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.11"; # Did you read the comment?
}
