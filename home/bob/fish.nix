{ pkgs, ... }:

{
  programs = {
    fish = {
      enable = true;
      shellAliases = {
        # Safety defaults
        cp = "cp -i";
        mv = "mv -i";
        rm = "rm -i";

        # Nix convenience
        nrs = "run0 nixos-rebuild switch";
        nrt = "run0 nixos-rebuild test";
        nrb = "run0 nixos-rebuild dry-build";
      };
      shellAbbrs = {
        # Git
        ga = "git add";
        gc = "git commit";
        gs = "git status";
        gd = "git diff";
        gp = "git push";

        # AI & Coding Assistants
        ai = "aider";
        aa = "aider --architect";

        # Document & Tools
        sy = "sioyek";

        # Taskwarrior & Timewarrior
        t = "task";
        ta = "task add";
        tin = "task add +inbox diff:M";
        tn = "task now";
        ts = "task start";
        td = "task done";
        tt = "taskwarrior-tui";
        tw = "timew";
        tws = "timew summary";
      };
      interactiveShellInit = ''
        set -g fish_greeting
      '';
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
