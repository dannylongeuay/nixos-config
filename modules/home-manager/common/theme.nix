{ config, lib, ... }:

{
  options.catppuccin_palette = lib.mkOption {
    type = lib.types.attrs;
    readOnly = true;
    description = "Colors of the active Catppuccin flavor, from the upstream palette.json.";
  };

  config.catppuccin_palette =
    (lib.importJSON "${config.catppuccin.sources.palette}/palette.json")
    .${config.catppuccin.flavor}.colors;

  config.catppuccin = {
    autoEnable = true;
    enable = true;
    flavor = "mocha";
    accent = "mauve";
  };

  config.xdg.enable = true;
}
