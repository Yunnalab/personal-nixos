{ noctalia, sable, ... }:

{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit noctalia sable; };
    users.cloudygirl = import ./home.nix;
    backupFileExtension = ".bak";
  };
}
