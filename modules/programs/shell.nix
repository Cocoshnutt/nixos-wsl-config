{ config, ... }:
let
  terminalOptions = config.flake.modules.homeManager.terminal-options;
in
{
  flake.modules.nixos.shell =
    { pkgs, ... }:
    {
      programs.fish.enable = true;
      # Keep Starship in the system profile as well as Home Manager so an
      # already-running Bash session survives the switch to Fish.
      environment.systemPackages = [
        pkgs.starship
        pkgs.wget
      ];
    };

  flake.modules.homeManager.terminal-options =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.myHome.terminal = {
        autoAttachTmux = lib.mkEnableOption "automatic tmux attachment in local interactive terminals";
        showBanner = lib.mkEnableOption "Fastfetch when opening a shell outside devenv";
        devenvIntegration = lib.mkEnableOption "the devenv Fish hook";
      };

      config.home.packages = lib.optionals config.myHome.terminal.devenvIntegration [ pkgs.devenv ];
    };

  flake.modules.homeManager.shell =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.myHome.terminal;
      focusTldrCache = pkgs.writeTextFile {
        name = "focus-tldr-cache";
        destination = "/bin/focus-tldr-cache";
        executable = true;
        text = ''
          #!${pkgs.python3}/bin/python3
          import hashlib
          import os
          from pathlib import Path
          import sys

          mode = sys.argv[1]
          cache = Path(sys.argv[2])
          bin_dirs = [Path(path) for path in sys.argv[3:]]

          commands = set()
          for bin_dir in bin_dirs:
              if not bin_dir.is_dir():
                  continue
              for entry in bin_dir.iterdir():
                  if (entry.is_file() or entry.is_symlink()) and os.access(entry, os.X_OK):
                      commands.add(entry.name)

          if mode == "hash":
              digest = hashlib.sha256("\0".join(sorted(commands)).encode()).hexdigest()
              print(digest)
              raise SystemExit

          if mode != "focus":
              raise SystemExit(f"unknown mode: {mode}")

          kept = set()
          if cache.is_dir():
              for page in cache.rglob("*.md"):
                  name = page.stem
                  candidate = name
                  keep = candidate in commands
                  while not keep and "-" in candidate:
                      candidate = candidate.rsplit("-", 1)[0]
                      keep = candidate in commands
                  if keep:
                      kept.add(name)
                  else:
                      page.unlink()

              directories = sorted(
                  (path for path in cache.rglob("*") if path.is_dir()),
                  key=lambda path: len(path.parts),
                  reverse=True,
              )
              for directory in directories:
                  try:
                      directory.rmdir()
                  except OSError:
                      pass

          print("\n".join(sorted(kept)))
        '';
      };
    in
    {
      imports = [ terminalOptions ];

      programs = {
        bash = {
          enable = true;
          historyFile = "\${XDG_STATE_HOME:-$HOME/.local/state}/bash/history";
        };

        fish = {
          enable = true;
          binds = {
            up.command = "history-prefix-search-backward";
            down.command = "history-prefix-search-forward";
          };
          functions = {
            fish_greeting = "";
            cheat = ''
              set -l bat_options \
                --language=markdown \
                --theme=Nord \
                --color=always \
                --style=plain \
                --paging=never \
                --wrap=character

              if test (count $argv) -gt 0
                command tldr $argv --markdown | command bat $bat_options
                return $pipestatus[1]
              end

              set -l cache_home "$HOME/.cache"
              if set -q XDG_CACHE_HOME; and test -n "$XDG_CACHE_HOME"
                set cache_home "$XDG_CACHE_HOME"
              end
              set -l cache_dir "$cache_home/tldr"
              set -l command_hash_file "$cache_dir/.cheat-command-hash"
              set -l managed_bin_dirs "${config.home.path}/bin" /run/current-system/sw/bin
              if set -q CHEAT_MANAGED_BIN_DIRS; and test -n "$CHEAT_MANAGED_BIN_DIRS"
                set managed_bin_dirs (string split : "$CHEAT_MANAGED_BIN_DIRS")
              end

              set -l command_hash (${focusTldrCache}/bin/focus-tldr-cache hash "$cache_dir" $managed_bin_dirs)
              set -l saved_hash
              if test -f "$command_hash_file"
                read saved_hash < "$command_hash_file"
              end
              set -l pages (${focusTldrCache}/bin/focus-tldr-cache focus "$cache_dir" $managed_bin_dirs)

              if test "$command_hash" != "$saved_hash"; or test (count $pages) -eq 0
                printf 'Refreshing TLDR pages for installed CLI tools...\n' >&2
                set -l update_output (command tldr --update 2>&1)
                set -l update_status $status
                if test (count $update_output) -gt 0
                  printf '%s\n' $update_output >&2
                end
                if test $update_status -ne 0; or string match -q 'Error:*' -- $update_output
                  printf 'Unable to update TLDR pages. Check the network and run `tldr --update`.\n' >&2
                  return 1
                end

                set pages (${focusTldrCache}/bin/focus-tldr-cache focus "$cache_dir" $managed_bin_dirs)
                if test (count $pages) -eq 0
                  printf 'No TLDR pages matched the installed CLI tools.\n' >&2
                  return 1
                end

                command mkdir -p "$cache_dir"; or return
                printf '%s\n' "$command_hash" > "$command_hash_file"; or return
                command rm -f "$cache_dir/.cheat-index-ready"
              end

              set -l selected (
                printf '%s\n' $pages \
                  | sort -u \
                  | fzf \
                    --height=85% \
                    --layout=reverse \
                    --border=rounded \
                    --info=inline-right \
                    --prompt='cheat> ' \
                    --header='Enter: open • Esc: cancel' \
                    --preview-window='right,60%,wrap' \
                    --preview 'tldr {} --markdown | bat --language=markdown --theme=Nord --color=always --style=plain --paging=never --wrap=character --terminal-width="$FZF_PREVIEW_COLUMNS"'
              )
              set -l picker_status $status

              if test $picker_status -eq 130
                return 0
              else if test $picker_status -ne 0
                return $picker_status
              else if test -z "$selected"
                return 0
              end

              command tldr "$selected" --markdown | command bat $bat_options
              return $pipestatus[1]
            '';
            j = ''
              set -l roots
              for root in 10_Inbox 20_Projects 30_Areas 40_Resources 50_Archive 60_System
                if test -d "$HOME/$root"
                  set -a roots "$root"
                end
              end

              if test (count $roots) -eq 0
                printf 'j: no numbered home directories found\n' >&2
                return 1
              end

              set -l selected (
                cd "$HOME"; or return
                fd \
                  --type directory \
                  --type symlink \
                  --hidden \
                  --exclude .git \
                  --exclude .devenv \
                  --exclude .direnv \
                  --exclude .MigrationBackup \
                  --exclude .obsidian \
                  --exclude .trash \
                  --exclude node_modules \
                  --exclude target \
                  . $roots \
                  | fzf \
                    --height=80% \
                    --layout=reverse \
                    --preview 'eza --tree --level=2 --color=always --group-directories-first {} 2>/dev/null'
              )

              if test -n "$selected"
                set selected "$HOME/$selected"
                if test -d "$selected"
                  cd "$selected"
                end
              end
            '';
          };
          shellAliases.clear = "command clear; and fastfetch";
          interactiveShellInit =
            lib.optionalString cfg.showBanner ''
              if test -z "$DEVENV_ROOT"
                fastfetch
              end
            ''
            + lib.optionalString cfg.autoAttachTmux ''
              if isatty stdin; and isatty stdout; and test -z "$TMUX"; and test -z "$SSH_CONNECTION"; and test -z "$SSH_TTY"; and command -q tmux
                tmux new-session -A -s Default -d
                tmux attach -t Default
              end
            ''
            + lib.optionalString cfg.devenvIntegration ''
              devenv hook fish | source
            '';
        };

        fzf = {
          enable = true;
          enableBashIntegration = false;
          enableFishIntegration = true;
          fileWidgetCommand = "";
          changeDirWidgetCommand = "";
        };

        fastfetch = {
          enable = true;
          settings.modules = [
            "title"
            "separator"
            "os"
            "host"
            "kernel"
            "uptime"
            "packages"
            "shell"
            "display"
            "de"
            "wm"
            "wmtheme"
            "theme"
            "icons"
            "font"
            "cursor"
            "terminal"
            "terminalfont"
            "cpu"
            "gpu"
            "memory"
            "swap"
            "disk"
            "localip"
            "battery"
            "poweradapter"
            "locale"
            "break"
            "colors"
          ];
        };

        starship = {
          enable = true;
          enableBashIntegration = false;
          enableFishIntegration = true;
          settings = {
            add_newline = true;
            command_timeout = 200;
            format = "[$directory$git_branch$git_status]($style)$character";

            character = {
              success_symbol = "[❯](bold cyan)";
              error_symbol = "[✗](bold cyan)";
            };

            directory = {
              truncation_length = 2;
              truncation_symbol = "…/";
              repo_root_style = "bold cyan";
              repo_root_format = "[$repo_root]($repo_root_style)[$path]($style)[$read_only]($read_only_style) ";
            };

            git_branch = {
              format = "[$branch]($style) ";
              style = "italic cyan";
            };

            git_status = {
              format = "[\$all_status](\$style)";
              style = "cyan";
              ahead = "⇡\${count} ";
              behind = "⇣\${count} ";
              diverged = "⇕⇡\${ahead_count}⇣\${behind_count} ";
              conflicted = " ";
              up_to_date = " ";
              untracked = "? ";
              modified = " ";
            };
          };
        };
      };

      home.shellAliases = {
        ls = "eza -lh --dereference --group-directories-first --icons=auto";
        tree = "eza -lh --dereference --group-directories-first --icons=auto --tree";
        du = "dust";
      };

      home.packages = with pkgs; [
        eza
        ripgrep
        fd
        tldr
        bat
        jq
        dust
      ];
    };
}
