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
      # Folder, git branch, and an arrow that turns red when a command fails.
      functions.fish_prompt = ''
        set -l arrow (test $status = 0; and echo cba6f7; or echo f38ba8)
        set_color cba6f7
        echo -n (prompt_pwd)
        set_color 7f849c
        fish_git_prompt ' %s'
        set_color $arrow
        echo -n ' ❯ '
        set_color normal
      '';
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
