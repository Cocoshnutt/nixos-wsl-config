{ ... }:
{
  flake.modules.nixos.git =
    { pkgs, ... }:
    {
      programs.git = {
        enable = true;
        config = {
          core.editor = "hx";
          init.defaultBranch = "main";
          pull.rebase = true;
          rebase.autoStash = true;
          push.autoSetupRemote = true;
        };
      };

      environment.systemPackages = [ pkgs.openssh ];
    };
}
