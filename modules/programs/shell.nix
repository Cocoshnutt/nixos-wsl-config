{ ... }:
{
  flake.modules.nixos.shell =
    { pkgs, ... }:
    let
      starshipConfig = (pkgs.formats.toml { }).generate "starship.toml" {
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
          format = "[$all_status]($style)";
          style = "cyan";
          ahead = "⇡\${count} ";
          behind = "⇣\${count} ";
          diverged = "⇕⇡\${ahead_count}⇣\${behind_count} ";
          conflicted = "conflict ";
          up_to_date = "ok ";
          untracked = "? ";
          modified = "modified ";
        };
      };
    in
    {
      programs.bash = {
        completion.enable = true;
        shellAliases = {
          nrs = "nh os switch .#wsl";
          ls = "eza -lh --group-directories-first --icons=auto";
          tree = "eza -lh --group-directories-first --icons=auto --tree";
          clear = "clear && fastfetch";
        };
        interactiveShellInit = ''
          bind "set completion-ignore-case on"

          export STARSHIP_CONFIG=${starshipConfig}
          eval "$(${pkgs.starship}/bin/starship init bash)"

          # The hook marker is already exported while devenv starts its child shell,
          # before DEVENV_ROOT is guaranteed to be available to bashrc.
          if [ -z "''${DEVENV_ROOT:-}" ] && [ -z "''${_DEVENV_HOOK_DIR:-}" ] && command -v fastfetch >/dev/null 2>&1; then
            fastfetch
          fi

          if [ -t 0 ] && [ -t 1 ] && [ -z "''${TMUX:-}" ] && [ -z "''${SSH_CONNECTION:-}" ] && [ -z "''${SSH_TTY:-}" ] && command -v tmux >/dev/null 2>&1; then
            tmux new-session -A -s Default -d
            tmux attach -t Default
          fi

          if command -v devenv >/dev/null 2>&1; then
            eval "$(devenv hook bash)"
          fi
        '';
      };

      environment = {
        sessionVariables = {
          EDITOR = "vis";
          VISUAL = "vis";
          MANPAGER = "vis -";
        };

        systemPackages = with pkgs; [
          bat
          devenv
          eza
          fastfetch
          fd
          fzf
          jq
          nh
          ripgrep
          starship
          tldr
          wget
        ];
      };
    };
}
