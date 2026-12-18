{
  programs.kitty = {
    enable = true;
    settings = {
      enable_audio_bell = false;
      confirm_os_window_close = 0;
      # let the window manager (Hyprland / AeroSpace) size new windows
      remember_window_size = "no";
    };
    font.name = "JetBrainsMono Nerd Font Mono";
    font.size = 14;
  };
}
