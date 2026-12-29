{
  description = "NixOS configuration for nixos";

  inputs = {
    # 跟随 nixos-unstable。
    # 注：登录界面键盘失灵与 Qt/SDDM 无关（曾误判为 Qt 6.11.2），真因是内核
    # 6.18.52 的 hid-asus 回归，见 devices/nixos/hardware-tweaks.nix 里的说明。
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };

    # Crychic：Matrix 客户端（v0.1.0 起替代 Sable），上游自带打包 flake 与
    # cachix 缓存，见 apps/home/crychic.nix。固定在 v0.1.0 tag；
    # 升级用 `nix flake update crychic`。不写 follows：它有自己的 nixpkgs 输入。
    crychic.url = "github:crychic-dev/crychic/v0.1.0";

    # LibreOffice 固定版本：不跟主 nixpkgs 更新（每次升级都从源码重编 LibreOffice
    # 要几十分钟）。钉在 2026-12-09 的 a349d4b，当前系统里的 libreoffice-qt 就是它；
    # 用 overlay 替换 pkgs.libreoffice-qt，详见 apps/nixos/nixpkgs-overrides.nix。
    # 要升级时把这里的 rev 换成新 commit 再 `nix flake lock`。
    nixpkgs-office.url = "github:NixOS/nixpkgs/a349d4b3ce421fa2a68b233bf13609665ebf0884";
  };

  outputs = { self, nixpkgs, home-manager, noctalia, crychic, nixpkgs-office, ... }:
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit noctalia crychic nixpkgs-office; };
        modules = [
          home-manager.nixosModules.home-manager
          ./devices/nixos/configuration.nix
          ./devices/nixos/fonts.nix
          ./home/cloudygirl
        ];
      };
    };
}
