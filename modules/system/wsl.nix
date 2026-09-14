{ inputs, ... }:
{
  flake.modules.nixos.wsl = {
    imports = [ inputs.nixos-wsl.nixosModules.default ];

    wsl = {
      enable = true;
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
