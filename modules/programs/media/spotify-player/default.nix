{
  inputs,
  lib,
  config,
  ...
}:
{
  # Add psst-src as an input, pointing to the specific branch

  # Removed: nixpkgs.config.allowUnfreePredicate for spotify

  home-manager.sharedModules = [
    (
      {
        pkgs,
        ...
      }:
      {
        # Add the custom psst package to your home environment
        home.packages = [
          # Removed: pkgs.spotify
          (pkgs.spotify-player.override {
            withNotify = false;
          }) # Using the custom spotify-player package
        ];
      }
    )
  ];
}
