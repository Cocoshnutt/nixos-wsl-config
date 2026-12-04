{ config, ... }:
let
  username = "nixos";
  modules = config.flake.modules;
in
{
  flake.lib.user = {
    inherit username;
    homeDirectory = "/home/${username}";
  };

  flake.modules.homeManager.user = {
    home = {
      inherit username;
      homeDirectory = "/home/${username}";
      stateVersion = "26.05";
    };
  };

  flake.modules.nixos.user = { pkgs, ... }: {
    users = {
      defaultUserShell = pkgs.fish;
      users.${username} = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
      };
    };

    home-manager.users.${username}.imports = [ modules.homeManager.wsl-user ];

    wsl.defaultUser = username;
    nix.settings.trusted-users = [
      "root"
      username
    ];
  };
}
