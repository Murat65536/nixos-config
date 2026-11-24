{
  pkgs,
  cliProxyApi,
  ...
}:

# n8n, Radicale, the camera/Hub page and the Cync lights bridge moved to
# schoolpi (Debian, plain user units) on 2026-11-08; the laptop reaches them
# over Tailscale at https://schoolpi.tailbda6a6.ts.net.
{
  systemd.user.services = {
    cli-proxy-api = {
      Unit = {
        Description = "CLIProxyAPI local inference proxy (Gemini for tools on this laptop)";
        ConditionPathExists = "%h/.config/cli-proxy-api/config.yaml";
      };
      Service = {
        Type = "simple";
        ExecStart = "${cliProxyApi}/bin/cli-proxy-api -config %h/.config/cli-proxy-api/config.yaml";
        Restart = "on-failure";
        RestartSec = "3s";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
