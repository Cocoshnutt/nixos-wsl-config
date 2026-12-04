{ inputs, ... }:
{
  flake.modules.homeManager.pi-coding-agent =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      agentDir = "${config.home.homeDirectory}/.pi/agent";
      subscriptionUsageSource = "./packages/pi-subscription-usage";
      billionContextSource = "npm:billion-context@0.1.218";
      defaults = (pkgs.formats.json { }).generate "pi-defaults.json" {
        defaultProvider = "openai";
        theme = "tokyonight";
      };
      configure = pkgs.writeShellApplication {
        name = "configure-pi-settings";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.jq
        ];
        text = ''
          agent_dir="$1"
          install -d -m 0700 "$agent_dir"
          settings="$agent_dir/settings.json"
          if [[ -L "$settings" ]]; then
            echo "Pi settings must be a writable regular file: $settings" >&2
            exit 1
          fi
          current=/dev/null
          if [[ -e "$settings" ]]; then
            jq -e 'type == "object"' "$settings" >/dev/null
            current="$settings"
          fi
          temporary="$(mktemp "$agent_dir/.settings.json.XXXXXX")"
          trap 'rm -f "$temporary"' EXIT
          jq --arg subscription_usage_source ${lib.escapeShellArg subscriptionUsageSource} \
            --arg billion_context_source ${lib.escapeShellArg billionContextSource} -s '
            def package_source:
              if type == "string" then .
              elif type == "object" then .source
              else null
              end;
            def is_managed_package:
              . == "npm:billion-context"
              or startswith("npm:billion-context@")
              or . == $subscription_usage_source
              or . == "npm:@specode/pi-subscription-usage"
              or startswith("npm:@specode/pi-subscription-usage@")
              or startswith("git:github.com/specode/pi-subscription-usage")
              or startswith("https://github.com/specode/pi-subscription-usage")
              or startswith("git+https://github.com/specode/pi-subscription-usage");
            reduce .[] as $item ({}; . * $item)
            | .packages = (
                [(.packages // [])[]
                  | select((((package_source // "") | is_managed_package) | not))]
                + [$subscription_usage_source, $billion_context_source]
              )
          ' "$current" ${defaults} > "$temporary"
          chmod 0600 "$temporary"
          mv -f "$temporary" "$settings"
        '';
      };
    in
    {
      home.packages = [
        inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      home.activation.piSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run ${lib.getExe configure} ${lib.escapeShellArg agentDir}
      '';

      home.file = {
        ".pi/agent/AGENTS.md".text = ''
          Use caveman lite communication: concise, complete sentences. Keep
          technical details and multi-step instructions clear. Use the caveman
          skill when requested; return to normal prose when the user asks.

          Ground factual claims in inspected code or verified documentation.
          Follow each repository's AGENTS.md and ask before filesystem changes
          unless the user has already explicitly authorized those changes.
        '';
        ".pi/agent/skills/caveman/SKILL.md".source = ./pi/caveman/SKILL.md;
        ".pi/agent/themes/tokyonight.json".source = ./pi/tokyonight.json;
        ".pi/agent/packages/pi-subscription-usage".source = inputs.pi-subscription-usage;
      };
    };
}
