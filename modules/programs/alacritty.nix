{ config, ... }:
{
  flake.wrappers.alacritty =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.alacritty ];

      settings = {
        env.TERM = "xterm-256color";

        window = {
          padding = {
            x = 10;
            y = 10;
          };
          dynamic_padding = false;
          decorations = "Full";
          opacity = 0.95;
        };

        scrolling = {
          history = 100000;
          multiplier = 3;
        };

        font = {
          size = 11.0;
          normal = {
            family = "JetBrainsMono Nerd Font Mono";
            style = "Regular";
          };
          bold = {
            family = "JetBrainsMono Nerd Font Mono";
            style = "Bold";
          };
          italic = {
            family = "JetBrainsMono Nerd Font Mono";
            style = "Italic";
          };
          bold_italic = {
            family = "JetBrainsMono Nerd Font Mono";
            style = "Bold Italic";
          };
        };

        cursor = {
          style = {
            shape = "Beam";
            blinking = "On";
          };
          vi_mode_style = {
            shape = "Block";
            blinking = "Off";
          };
          blink_interval = 500;
          unfocused_hollow = true;
        };

        mouse.hide_when_typing = true;

        terminal.shell = {
          program = "/run/current-system/sw/bin/bash";
          args = [ "-l" ];
        };

        keyboard.bindings = [
          {
            key = "N";
            mods = "Control|Shift";
            action = "CreateNewWindow";
          }
          {
            key = "C";
            mods = "Control|Shift";
            action = "Copy";
          }
          {
            key = "V";
            mods = "Control|Shift";
            action = "Paste";
          }
          {
            key = "F";
            mods = "Control|Shift";
            action = "SearchForward";
          }
          {
            key = "Key0";
            mods = "Control";
            action = "ResetFontSize";
          }
          {
            key = "Equals";
            mods = "Control";
            action = "IncreaseFontSize";
          }
          {
            key = "Minus";
            mods = "Control";
            action = "DecreaseFontSize";
          }
        ];

        colors = {
          primary = {
            background = "#1a1b26";
            foreground = "#c0caf5";
          };
          cursor = {
            text = "#1a1b26";
            cursor = "#c0caf5";
          };
          vi_mode_cursor = {
            text = "#1a1b26";
            cursor = "#7aa2f7";
          };
          selection = {
            text = "#c0caf5";
            background = "#28344a";
          };
          normal = {
            black = "#15161e";
            red = "#f7768e";
            green = "#9ece6a";
            yellow = "#e0af68";
            blue = "#7aa2f7";
            magenta = "#bb9af7";
            cyan = "#7dcfff";
            white = "#a9b1d6";
          };
          bright = {
            black = "#414868";
            red = "#f7768e";
            green = "#9ece6a";
            yellow = "#e0af68";
            blue = "#7aa2f7";
            magenta = "#bb9af7";
            cyan = "#7dcfff";
            white = "#c0caf5";
          };
          dim = {
            black = "#16161e";
            red = "#db4b4b";
            green = "#73daca";
            yellow = "#e0af68";
            blue = "#2ac3de";
            magenta = "#ff9e64";
            cyan = "#7dcfff";
            white = "#565f89";
          };
        };
      };
    };

  flake.modules.nixos.alacritty =
    { pkgs, ... }:
    {
      imports = [ config.flake.wrappers.alacritty.install ];

      wrappers.alacritty.enable = true;

      fonts = {
        fontconfig.enable = true;
        packages = [ pkgs.nerd-fonts.jetbrains-mono ];
      };
    };
}
