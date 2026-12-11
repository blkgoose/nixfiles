{
  config,
  lib,
  pkgs,
  ...
}:
let
  mkClaudeService = name: dir: {
    Unit = {
      Description = "Claude (${name})";
      After = [ "network.target" ];
    };

    Service = {
      Type = "simple";
      WorkingDirectory = dir;
      ExecStart = "${pkgs.writeShellScript "claude-remote-control-${name}" ''
        session_name="${name} $(date '+%Y-%m-%d %-H:%M')"
        ${pkgs.unstable.claude-code}/bin/claude remote-control --name "$session_name" -c
        exec ${pkgs.unstable.claude-code}/bin/claude remote-control --name "$session_name"
      ''}";
      Restart = "always";
      RestartSec = 5;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };
  };
in
{
  options.claude.sessions = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    example = {
      nix = "%h/.config/nix";
    };
    description = "Claude remote-control sessions to keep running, as session name to working directory. Each becomes the user service claude-<name>.";
  };

  config.systemd.user.services = lib.mapAttrs' (
    name: dir: lib.nameValuePair "claude-${name}" (mkClaudeService name dir)
  ) config.claude.sessions;
}
