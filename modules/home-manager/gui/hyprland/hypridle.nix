{ config, lib, ... }:

let
  dpms = action: "hyprctl dispatch 'hl.dsp.dpms({ action = \"${action}\" })'";
in
{
  config = {
    services.hypridle = {
      enable = true;
      settings = {
        general = {
          lock_cmd = "pidof hyprlock || hyprlock";
          before_sleep_cmd = "loginctl lock-session";
          after_sleep_cmd = dpms "enable";
        };
        listener =
          [
            {
              timeout = 300;
              on-timeout = "loginctl lock-session";
            }
            {
              timeout = 330;
              on-timeout = dpms "disable";
              on-resume = dpms "enable";
            }
          ]
          ++ lib.optional (config.hypridle_suspend_timeout != null) {
            timeout = config.hypridle_suspend_timeout;
            on-timeout = "systemctl suspend";
          };
      };
    };
  };
  options = {
    hypridle_suspend_timeout = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      example = 900;
      description = "Seconds of inactivity before suspending; null never suspends.";
    };
  };
}
