{ ... }:
let
  username = "nixos";
in
{
  flake.lib.user = {
    inherit username;
    homeDirectory = "/home/${username}";
  };

  flake.modules.nixos.user = { pkgs, ... }: {
    users = {
      defaultUserShell = pkgs.bashInteractive;
      users.${username} = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
      };
    };

    wsl.defaultUser = username;
    nix.settings.trusted-users = [
      "root"
      username
    ];
  };
}
