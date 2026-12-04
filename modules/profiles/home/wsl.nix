{ config, ... }:
{
  flake.modules.homeManager.wsl-user =
    { ... }:
    {
      imports = with config.flake.modules.homeManager; [
        user
        shell
        pi-coding-agent
      ];

      myHome.terminal = {
        autoAttachTmux = true;
        showBanner = true;
        devenvIntegration = true;
      };

      programs.nh.enable = true;

      home = {
        sessionVariables = {
          EDITOR = "vis";
          VISUAL = "vis";
          MANPAGER = "vis -";
        };
        shellAliases.nrs = "nh os switch path:.#wsl --no-write-lock-file";
      };
    };
}
