{ config, ... }:
{
  flake.wrappers.tmux =
    {
      config,
      lib,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.tmux ];

      options.clipboardMode = lib.mkOption {
        type = lib.types.enum [
          "internal"
          "windows"
        ];
        default = "windows";
        description = "Clipboard backend for the copy-mode y binding.";
      };

      # The upstream typed defaults intentionally add generic bindings. This
      # wrapper keeps the laptop tmux behavior exact and only changes the
      # clipboard backend and Tokyo Night colors for WSL.
      config.constructFiles.generatedConfig.content = lib.mkForce ''
        set -g default-terminal "screen-256color"
        set -ga terminal-overrides ",*256col*:Tc"

        set -g set-clipboard on
        set -g detach-on-destroy off
        set -g escape-time 0
        set -g history-limit 1000000
        set -g mouse on
        set -g status-interval 3
        set -g allow-passthrough on
        set -g status-position bottom
        set -g extended-keys on
        set -g extended-keys-format csi-u

        unbind C-b
        set -g prefix C-Space
        set -g prefix2 C-@
        bind C-Space send-prefix
        bind C-@ send-prefix

        unbind r
        bind r source-file ${config.constructFiles.generatedConfig.path}

        unbind %
        bind \\ split-window -h -c "#{pane_current_path}"

        unbind \"
        bind - split-window -v -c "#{pane_current_path}"

        bind c new-window -c "#{pane_current_path}"

        bind -r j resize-pane -D 5
        bind -r k resize-pane -U 5
        bind -r l resize-pane -R 5
        bind -r h resize-pane -L 5
        bind -r m resize-pane -Z

        set-window-option -g mode-keys vi
        bind-key -T copy-mode-vi 'v' send -X begin-selection
        bind -T copy-mode-vi 'y' send-keys -X ${
          if config.clipboardMode == "windows" then
            ''copy-pipe-and-cancel "clip.exe"''
          else
            "copy-selection-and-cancel"
        }
        bind P paste-buffer

        bind -r S-Left run 'tmux swap-window -d -t #{e|-|:#I,1}'
        bind -r S-Right run 'tmux swap-window -d -t #{e|+|:#I,1}'

        unbind -T copy-mode-vi MouseDragEnd1Pane

        set -g base-index 1
        set -g pane-base-index 1
        set -g renumber-windows on

        fg="#c0caf5"
        muted="#565f89"
        bg_highlight="#292e42"
        green="#9ece6a"
        blue="#7aa2f7"
        cyan="#7dcfff"

        set -g status-position top
        set -g status-left-length 100
        set -g status-style "fg=''${fg},bg=default"
        set -g status-left "#[fg=''${green},bold]#S #[fg=''${fg},nobold]| "
        set -g status-right ""
        set -g window-status-current-format "#[fg=''${cyan},bold] * #[underscore]#I:#W#[nounderscore]#{?window_zoomed_flag, Z,}"
        set -g window-status-format " #I:#W"
        set -g message-style "fg=''${fg},bg=default"
        set -g mode-style "fg=#1a1b26,bg=''${blue}"
        set -g pane-border-style "fg=''${muted}"
        set -g pane-active-border-style "fg=''${green}"
      '';
    };

  flake.modules.nixos.tmux = {
    imports = [ config.flake.wrappers.tmux.install ];

    wrappers.tmux = {
      enable = true;
      clipboardMode = "windows";
    };
  };
}
