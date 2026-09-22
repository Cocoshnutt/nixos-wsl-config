{ config, ... }:
{
  flake.wrappers.helix =
    {
      pkgs,
      wlib,
      ...
    }:
    let
      lazygit = config.flake.wrappers.lazygit.wrap { inherit pkgs; };

      helixPopup = pkgs.writeShellApplication {
        name = "helix-popup";
        runtimeInputs = with pkgs; [
          coreutils
          git
          tmux
        ];
        text = ''
          popup_kind="''${1:-terminal-root}"
          starting_path="''${2:-$PWD}"

          if [[ ! -d "$starting_path" ]]; then
            starting_path="$(dirname "$starting_path")"
          fi

          if [[ ! -d "$starting_path" ]]; then
            starting_path="$PWD"
          fi

          working_directory="$starting_path"

          if [[ "$popup_kind" != "terminal" ]]; then
            if git_root="$(git -C "$starting_path" rev-parse --show-toplevel 2>/dev/null)"; then
              working_directory="$git_root"
            else
              search_path="$starting_path"
              project_markers=(
                Cargo.toml
                flake.nix
                devenv.nix
                devenv.yaml
                package.json
                pyproject.toml
                go.mod
              )

              while true; do
                for marker in "''${project_markers[@]}"; do
                  if [[ -e "$search_path/$marker" ]]; then
                    working_directory="$search_path"
                    break 2
                  fi
                done

                [[ "$search_path" == "/" ]] && break
                search_path="$(dirname "$search_path")"
              done
            fi
          fi

          if [[ -z "''${TMUX:-}" ]]; then
            printf 'Helix popups require tmux.\n' >&2
            exit 1
          fi

          case "$popup_kind" in
            terminal | terminal-root)
              popup_command=${pkgs.bashInteractive}/bin/bash
              ;;
            lazygit)
              popup_command=${lazygit}/bin/lazygit
              ;;
            *)
              printf 'Unknown popup type: %s\n' "$popup_kind" >&2
              exit 2
              ;;
          esac

          exec tmux display-popup \
            -E \
            -d "$working_directory" \
            -h '90%' \
            -w '90%' \
            "$popup_command"
        '';
      };
    in
    {
      imports = [ wlib.wrapperModules.helix ];

      aliases = [
        "helix"
        "vi"
        "vim"
      ];

      settings = {
        theme = "tokyonight-transparent";

        editor = {
          line-number = "relative";
          cursorline = true;
          true-color = true;
          scrolloff = 8;
          idle-timeout = 100;
          completion-timeout = 100;
          completion-trigger-len = 1;
          preview-completion-insert = false;
          auto-format = true;
          bufferline = "multiple";
          color-modes = true;
          popup-border = "all";
          default-yank-register = "+";
          end-of-line-diagnostics = "hint";

          gutters = [
            "diagnostics"
            "spacer"
            "line-numbers"
            "spacer"
            "diff"
          ];

          search.smart-case = true;

          lsp = {
            display-messages = true;
            display-progress-messages = true;
            display-inlay-hints = true;
          };

          inline-diagnostics = {
            cursor-line = "warning";
            other-lines = "disable";
          };

          statusline = {
            left = [
              "mode"
              "spinner"
              "file-name"
              "read-only-indicator"
              "file-modification-indicator"
            ];
            right = [
              "diagnostics"
              "version-control"
              "selections"
              "position"
              "file-type"
            ];
            separator = "│";
            mode = {
              normal = "NORMAL";
              insert = "INSERT";
              select = "SELECT";
            };
          };

          clipboard-provider.custom = {
            yank.command = "clip.exe";
            paste = {
              command = "powershell.exe";
              args = [
                "-NoProfile"
                "-NonInteractive"
                "-Command"
                "[Console]::Out.Write((Get-Clipboard -Raw))"
              ];
            };
          };
        };

        keys = {
          normal = {
            K = "hover";
            "C-/" = ":sh helix-popup terminal-root \"%{file_path_absolute}\"";
            "C-_" = ":sh helix-popup terminal-root \"%{file_path_absolute}\"";

            space = {
              f = {
                f = "file_picker";
                g = "global_search";
                b = "buffer_picker";
                h = "command_palette";
                t = ":sh helix-popup terminal-root \"%{file_path_absolute}\"";
                T = ":sh helix-popup terminal \"%{current_working_directory}\"";
              };

              g = {
                f = "changed_file_picker";
                g = ":sh helix-popup lazygit \"%{file_path_absolute}\"";
              };

              l = {
                a = "code_action";
                r = "rename_symbol";
                f = ":format";
                d = "diagnostics_picker";
                q = "workspace_diagnostics_picker";
                i = ":echo \"Run hx --health %{language} for LSP status\"";
              };
            };
          };

          insert = {
            "C-space" = "completion";
            "C-/" = ":sh helix-popup terminal-root \"%{file_path_absolute}\"";
            "C-_" = ":sh helix-popup terminal-root \"%{file_path_absolute}\"";
          };
        };
      };

      languages = {
        language-server.nixd = {
          command = "nixd";
          config.nixd.formatting.command = [ "nixfmt" ];
        };

        language = [
          {
            name = "bash";
            language-servers = [ "bash-language-server" ];
            indent = {
              tab-width = 2;
              unit = "  ";
            };
          }
          {
            name = "markdown";
            language-servers = [ "marksman" ];
            indent = {
              tab-width = 2;
              unit = "  ";
            };
          }
          {
            name = "nix";
            language-servers = [ "nixd" ];
            formatter.command = "nixfmt";
            auto-format = true;
            indent = {
              tab-width = 2;
              unit = "  ";
            };
          }
          {
            name = "rust";
            language-servers = [ "rust-analyzer" ];
            indent = {
              tab-width = 2;
              unit = "  ";
            };
          }
          {
            name = "slint";
            language-servers = [ "slint-lsp" ];
            indent = {
              tab-width = 2;
              unit = "  ";
            };
          }
        ];
      };

      themes.tokyonight-transparent = {
        inherits = "tokyonight";
        "ui.background".fg = "fg";
        "ui.help".fg = "fg";
        "ui.menu".fg = "fg";
        "ui.popup".fg = "border-highlight";
        "ui.text.info".fg = "fg";
      };

      runtimePkgs = with pkgs; [
        bash-language-server
        fd
        git
        helixPopup
        lazygit
        marksman
        nixd
        nixfmt
        ripgrep
      ];
    };

  flake.modules.nixos.helix = {
    imports = [ config.flake.wrappers.helix.install ];

    wrappers.helix.enable = true;
  };
}
