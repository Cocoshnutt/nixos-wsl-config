{
  config,
  inputs,
  ...
}:
let
  system = "x86_64-linux";
  modules = config.flake.modules;
in
{
  flake.modules.nixos.wsl-host = {
    imports = with modules.nixos; [
      nix
      wsl
      home-manager
      user
      shell
      git
      vis
      lazygit
      tmux
      atb-cli
    ];

    networking.hostName = "nixos-wsl";
    time.timeZone = "Etc/UTC";
    system.stateVersion = "26.05";
  };

  flake.nixosConfigurations.wsl = inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    modules = [ modules.nixos.wsl-host ];
  };
}
