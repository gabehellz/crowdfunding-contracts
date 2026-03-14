{ pkgs, ... }:

{
  packages = [ pkgs.slither-analyzer ];
  
  dotenv.enable = true;

  languages.solidity = {
    enable = true;
    foundry.enable = true;
  };
}
