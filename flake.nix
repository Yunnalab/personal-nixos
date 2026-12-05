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

    # Sable：Matrix 客户端（Element 的平替），上游自带打包 flake，见
    # apps/home/sable.nix。刻意不写 inputs.nixpkgs.follows：它的包要用
    # pnpm_12 / electron_45，本机锁定的 nixpkgs 里还没有这两个属性，
    # 跟随会让求值直接失败。它自带 nixpkgs 输入，各版本互不影响。
    sable.url = "git+https://git.sable.moe/SableClient/sable-next?ref=main";
  };

  outputs = { self, nixpkgs, home-manager, noctalia, sable, ... }:
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit noctalia sable; };
        modules = [
          home-manager.nixosModules.home-manager
          ./devices/nixos/configuration.nix
          ./devices/nixos/fonts.nix
          ./home/cloudygirl
        ];
      };
    };
}
