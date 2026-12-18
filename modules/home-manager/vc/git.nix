{
  catppuccin.delta.enable = false;
  programs = {
    delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        navigate = true;
        line-numbers = true;
        side-by-side = true;
      };
    };
    fish = {
      shellAbbrs = {
        ga = "git add -A";
        gap = "git add -p";
        gb = "git branch";
        gbd = "git branch -d";
        gbD = "git branch -D";
        gc = "git checkout";
        gcb = "git checkout -b";
        gd = "git diff";
        gdh = "git diff HEAD";
        gds = "git diff --staged";
        glo = "git log --oneline";
        gm = "git merge";
        gma = "git merge --abort";
        gmc = "git merge --continue";
        gpl = "git pull";
        gpu = "git push";
        gs = "git status";
        g = "git";
      };
      functions = {
        _gcm = /* fish */ ''
          argparse h/help b/breaking -- $argv; or return
          set -l breaking ""
          if set -q _flag_breaking
              set breaking '!'
          end
          switch (count $argv)
              case 4
                  git commit -m "$argv[1]($argv[3])$breaking: $argv[2] $argv[4]"
              case 3
                  git commit -m "$argv[1](*)$breaking: $argv[2] $argv[3]"
              case '*'
                  echo "Incorrect number of arguments" >&2
                  return 1
          end
        '';
        gfeat = /* fish */ ''_gcm feat ":sparkles:" $argv'';
        gfix = /* fish */ ''_gcm fix ":bug:" $argv'';
        gperf = /* fish */ ''_gcm perf ":zap:" $argv'';
        gchore = /* fish */ ''_gcm chore ":wrench:" $argv'';
        grefactor = /* fish */ ''_gcm refactor ":recycle:" $argv'';
        gstyle = /* fish */ ''_gcm style ":art:" $argv'';
        gdocs = /* fish */ ''_gcm docs ":pencil:" $argv'';
      };
    };
    gh = {
      enable = true;
      settings.git_protocol = "ssh";
    };
    git = {
      enable = true;
      signing.format = "openpgp";
      settings = {
        user = {
          name = "dannylongeuay";
          email = "dannylongeuay@yahoo.com";
        };
        advice.statusHints = false;
        color.ui = true;
        init.defaultBranch = "main";
        merge.conflictstyle = "diff3";
      };
    };
  };
}
