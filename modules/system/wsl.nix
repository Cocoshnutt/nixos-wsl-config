{ inputs, lib, ... }:
{
  flake.modules.nixos.wsl = {
    imports = [ inputs.nixos-wsl.nixosModules.default ];

    environment.sessionVariables.NIX_LD_LIBRARY_PATH = lib.mkForce "/run/current-system/sw/share/nix-ld/lib:/run/opengl-driver/lib";

    wsl = {
      enable = true;
      useWindowsDriver = true;
      interop.includePath = true;
      wslConf = {
        boot.systemd = true;
        interop = {
          enabled = true;
          appendWindowsPath = true;
        };
        network = {
          generateHosts = true;
          generateResolvConf = true;
        };
      };
    };
  };
}
