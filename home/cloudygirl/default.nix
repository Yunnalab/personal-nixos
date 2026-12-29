{ noctalia, crychic, ... }:

{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit noctalia crychic; };
    users.cloudygirl = import ./home.nix;
    backupFileExtension = ".bak";
  };
}
