{
  config,
  pkgs,
  inputs,
  lib,
  ...
}:

{
  # Configuration files
  xdg.configFile = {
    # Main caelestia shell configuration
    "quickshell/caelestia" = {
      source = ./shell;
      recursive = true;
    };
  };

  # Environment variables
  home.sessionVariables = {
    C_DATA = "${config.xdg.dataHome}/caelestia";
    C_STATE = "${config.xdg.stateHome}/caelestia";
    C_CACHE = "${config.xdg.cacheHome}/caelestia";
    C_CONFIG = "${config.xdg.configHome}/caelestia";
  };
}
