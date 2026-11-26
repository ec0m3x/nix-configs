{
  description = "3c0m3x's nix config";

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    # You can access packages and modules from different nixpkgs revs
    # at the same time. Here's an working example:
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # Also see the 'unstable-packages' overlay at 'overlays/default.nix'.

    # Home manager
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Niri - Scrollable-tiling Wayland compositor
    niri.url = "github:sodiboo/niri-flake";
    niri.inputs.nixpkgs.follows = "nixpkgs";

    # Noctalia - Desktop shell for Wayland
    noctalia.url = "github:noctalia-dev/noctalia-shell";
    noctalia.inputs.nixpkgs.follows = "nixpkgs";

    # Zen Browser - Privacy-focused Firefox fork
    zen-browser.url = "github:0xc000022070/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs";

    # ComfyUI - AI image generation (Nix flake with CUDA support)
    comfyui-nix.url = "github:utensils/comfyui-nix";

    # Unstable-Paketbasis und Module für das MacBook.
    nixpkgs-darwin.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs-darwin";
    home-manager-darwin.url = "github:nix-community/home-manager/master";
    home-manager-darwin.inputs.nixpkgs.follows = "nixpkgs-darwin";

    # disko - deklarative Disk-Layouts (Homelab-Hosts, nixos-anywhere)
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # sops-nix - verschlüsselte Secrets im Repo (Homelab-Hosts)
    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    home-manager-darwin,
    niri,
    noctalia,
    zen-browser,
    comfyui-nix,
    nix-darwin,
    disko,
    sops-nix,
    ...
  } @ inputs: let
    # Supported systems for your flake packages, shell, etc.
    systems = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
    # This is a function that generates an attribute by calling a function you
    # pass to it, with each system as an argument
    forAllSystems = nixpkgs.lib.genAttrs systems;
  in {
    # Your custom packages
    # Accessible through 'nix build', 'nix shell', etc
    packages = forAllSystems (system: import ./pkgs nixpkgs.legacyPackages.${system});
    # Formatter for your nix files, available through 'nix fmt'
    # Other options beside 'alejandra' include 'nixpkgs-fmt'
    formatter = forAllSystems (system:
      nixpkgs.legacyPackages.${system}.writeShellScriptBin "alejandra" ''
        if [ $# -eq 0 ]; then
          exec ${nixpkgs.legacyPackages.${system}.alejandra}/bin/alejandra .
        else
          exec ${nixpkgs.legacyPackages.${system}.alejandra}/bin/alejandra "$@"
        fi
      '');

    # Your custom packages and modifications, exported as overlays
    overlays = import ./overlays {inherit inputs;};
    # Reusable nixos modules you might want to export
    # These are usually stuff you would upstream into nixpkgs
    nixosModules = import ./modules/nixos;
    # Reusable home-manager modules you might want to export
    # These are usually stuff you would upstream into home-manager
    homeManagerModules = import ./modules/home-manager;

    # NixOS configuration entrypoint
    # Available through 'nixos-rebuild --flake .#your-hostname'
    nixosConfigurations = {
      nix-ai = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          # > Our main nixos configuration file <
          ./hosts/nix-ai/configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = {inherit inputs;};
            home-manager.users.ecomex = import ./home-manager/home-nix-ai.nix;
          }
        ];
      };

      # Homelab-Hosts (ehemals Proxmox pve01–pve03), Installation via
      # nixos-anywhere: siehe docs/homelab-migration.md
      hl01 = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          disko.nixosModules.disko
          sops-nix.nixosModules.sops
          ./hosts/hl01/configuration.nix
        ];
      };
      hl02 = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          disko.nixosModules.disko
          sops-nix.nixosModules.sops
          ./hosts/hl02/configuration.nix
        ];
      };
      hl03 = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          disko.nixosModules.disko
          sops-nix.nixosModules.sops
          ./hosts/hl03/configuration.nix
        ];
      };
    };

    # Darwin (macOS) configuration entrypoint
    # Available through 'darwin-rebuild switch --flake .#nix-mac'
    darwinConfigurations.nix-mac = nix-darwin.lib.darwinSystem {
      system = "aarch64-darwin";
      specialArgs = {inherit inputs;};
      modules = [
        ./hosts/nix-mac/configuration.nix
        home-manager-darwin.darwinModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "backup";
          home-manager.extraSpecialArgs = {inherit inputs;};
          home-manager.users.ecomex = import ./home-manager/home-nix-mac.nix;
        }
      ];
    };
  };
}
