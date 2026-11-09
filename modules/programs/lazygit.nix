{ config, ... }:
{
  flake.wrappers.lazygit =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      yaml = pkgs.formats.yaml { };
      configFile = yaml.generate "lazygit-config.yml" config.settings;
    in
    {
      imports = [ wlib.modules.default ];

      options.settings = lib.mkOption {
        type = yaml.type;
        default = { };
        description = "Lazygit YAML configuration.";
      };

      config = {
        package = lib.mkDefault pkgs.lazygit;
        flags."--use-config-file" = configFile;
        runtimePkgs = with pkgs; [
          git
          openssh
        ];
        passthru.configFile = configFile;
        settings = {
          gui = {
            scrollHeight = 2;
            mouseEvents = true;
            nerdFontsVersion = "3";
            showFileIcons = true;
            showRandomTip = false;
            showCommandLog = true;
            border = "rounded";
            theme = {
              activeBorderColor = [
                "#7aa2f7"
                "bold"
              ];
              inactiveBorderColor = [ "#565f89" ];
              searchingActiveBorderColor = [
                "#e0af68"
                "bold"
              ];
              optionsTextColor = [ "#7dcfff" ];
              selectedLineBgColor = [ "#28344a" ];
              inactiveViewSelectedLineBgColor = [ "#24283b" ];
              cherryPickedCommitFgColor = [ "#7aa2f7" ];
              cherryPickedCommitBgColor = [ "#bb9af7" ];
              markedBaseCommitFgColor = [ "#7aa2f7" ];
              markedBaseCommitBgColor = [ "#e0af68" ];
              unstagedChangesColor = [ "#f7768e" ];
              defaultFgColor = [ "#c0caf5" ];
            };
          };

          git = {
            autoFetch = true;
            fetchAll = true;
            autoForwardBranches = "onlyMainBranches";
            mainBranches = [
              "main"
              "master"
            ];
          };

          os = {
            edit = "vis -- {{filename}}";
            editAtLine = "vis +{{line}} -- {{filename}}";
            editAtLineAndWait = "vis +{{line}} -- {{filename}}";
            editInTerminal = true;
            openDirInEditor = "vis -- {{dir}}";
          };

          keybinding.universal = {
            quit = "q";
            return = "<esc>";
            prevItem = "k";
            nextItem = "j";
            prevBlock = "h";
            nextBlock = "l";
          };
        };
      };
    };

  flake.modules.nixos.lazygit = {
    imports = [ config.flake.wrappers.lazygit.install ];

    wrappers.lazygit.enable = true;
  };
}
