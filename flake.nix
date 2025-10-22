{
  description = "A simple flake for an atomic system";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-25.05";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:Sly-Harvey/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    neovim = {
      url = "github:Sly-Harvey/nvim";
      flake = false;
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nur.url = "github:nix-community/NUR";
    betterfox = {
      url = "github:yokoffing/Betterfox";
      flake = false;
    };
    thunderbird-catppuccin = {
      url = "github:catppuccin/thunderbird";
      flake = false;
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvchad4nix = {
      url = "github:nix-community/nix4nvchad";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    libfprint-compiled = {
      url = "github:Shadowsniper784/fprintd-compiled";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    astal = {
      url = "github:aylur/astal";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      stylix,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      settings = {
        # User configuration
        username = "shadow"; # automatically set with install.sh and live-install.sh
        editor = "vscode"; # nixvim, vscode, helix, nvchad, neovim, emacs (WIP)
        browser = "firefox"; # firefox, floorp, zen
        terminal = "kitty"; # kitty, alacritty, wezterm
        terminalFileManager = "yazi"; # yazi or lf
        sddmTheme = "purple_leaves"; # astronaut, black_hole, purple_leaves, jake_the_dog, hyprland_kath
        wallpaper = "test.jpg"; # see modules/themes/wallpapers

        # System configuration
        videoDriver = "intel"; # CHOOSE YOUR GPU DRIVERS (nvidia, amdgpu or intel)
        hostname = "Laptop"; # CHOOSE A HOSTNAME HERE
        locale = "en_GB.UTF-8"; # CHOOSE YOUR LOCALE
        timezone = "Europe/London"; # CHOOSE YOUR TIMEZONE
        kbdLayout = "gb"; # CHOOSE YOUR KEYBOARD LAYOUT
        kbdVariant = "extd"; # CHOOSE YOUR KEYBOARD VARIANT (Can leave empty)
        consoleKeymap = "uk"; # CHOOSE YOUR CONSOLE KEYMAP (Affects the tty?)
      };

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      templates = import ./dev-shells;
      overlays = import ./overlays { inherit inputs settings; };
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);
      nixosConfigurations = {
        Default = nixpkgs.lib.nixosSystem {
          system = forAllSystems (system: system);
          specialArgs = {
            inherit self inputs outputs;
          }
          // settings;
          modules = [
            ./hosts/Default/configuration.nix
            stylix.nixosModules.stylix
          ];
        };
        Laptop = nixpkgs.lib.nixosSystem {
          system = forAllSystems (system: system);
          specialArgs = {
            inherit self inputs outputs;
          }
          // settings;
          modules = [
            ./hosts/Laptop/configuration.nix
            stylix.nixosModules.stylix
          ];
        };
        Desktop = nixpkgs.lib.nixosSystem {
          system = forAllSystems (system: system);
          specialArgs = {
            inherit self inputs outputs;
          }
          // settings;
          modules = [
            ./hosts/Laptop/configuration.nix
            stylix.nixosModules.stylix
          ];
        };
      };
    };
}
