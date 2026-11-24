{ pkgs, ... }:

# ActivityWatch: time per app and window on this laptop, kept locally by
# aw-server (web UI and API at http://127.0.0.1:5600).
#
# niri is Wayland, where ActivityWatch's own window watcher (X11 only) sees
# nothing. awatcher replaces it: it reads the active window through
# wlr-foreign-toplevel-management and idle time through ext-idle-notify-v1,
# both of which niri provides.
#
# Every 30 minutes, activitywatch-send-stats sends yesterday's and today's
# active (not idle) time per app and window title to the stats page
# (n8n workflow "Screen time" on schoolpi, which sorts it into categories with
# its "Screen time categories" table). The key is in
# ~/.config/stats/screen-time-key; without it the timer does nothing.
let
  sendStats = pkgs.writeShellApplication {
    name = "activitywatch-send-stats";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      jq
    ];
    text = ''
      key_file="$HOME/.config/stats/screen-time-key"
      url="https://stats.muratbayraktar.dev/webhook/stats/screen-time"

      for days_ago in 1 0; do
        day=$(date -d "-$days_ago day" +%F)
        period="$(date -d "$day 00:00" --iso-8601=seconds)/$(date -d "$day 00:00 +1 day" --iso-8601=seconds)"

        # Window time while not idle, added up per app and title (ActivityWatch's query language).
        query=$(jq -n --arg period "$period" '{
          timeperiods: [$period],
          query: [
            "afk = query_bucket(find_bucket(\"aw-watcher-afk_\"));",
            "win = query_bucket(find_bucket(\"aw-watcher-window_\"));",
            "win = filter_period_intersect(win, filter_keyvals(afk, \"status\", [\"not-afk\"]));",
            "RETURN = merge_events_by_keys(win, [\"app\", \"title\"]);"
          ]
        }')
        rows=$(curl -fsS -X POST -H 'Content-Type: application/json' --data "$query" \
          http://127.0.0.1:5600/api/0/query/ |
          jq '[.[0][] | {app: .data.app, title: .data.title, seconds: .duration}]')

        # The key goes in a header read from a file descriptor, so it never shows in the process list.
        jq -n --arg day "$day" --argjson rows "$rows" '{day: $day, rows: $rows}' |
          curl -fsS -A dayplan -X POST -H 'Content-Type: application/json' \
            -H @<(printf 'X-Stats-Key: %s\n' "$(cat "$key_file")") \
            --data @- "$url"
        echo
      done
    '';
  };
in
{
  services.activitywatch = {
    enable = true;
    package = pkgs.aw-server-rust;
    watchers.awatcher.package = pkgs.awatcher;
  };

  # awatcher needs the Wayland session: start it with niri, stop it with niri,
  # and retry if it ever starts before the compositor is ready.
  systemd.user.services.activitywatch-watcher-awatcher = {
    Unit = {
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Restart = "on-failure";
      RestartSec = "5s";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.services.activitywatch-send-stats = {
    Unit = {
      Description = "Send ActivityWatch totals to the stats page";
      After = [ "activitywatch.service" ];
      ConditionPathExists = "%h/.config/stats/screen-time-key";
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${sendStats}/bin/activitywatch-send-stats";
    };
  };

  systemd.user.timers.activitywatch-send-stats = {
    Unit.Description = "Send ActivityWatch totals to the stats page every 30 minutes";
    Timer = {
      OnCalendar = "*:0/30";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };

  home.packages = [ sendStats ];
}
