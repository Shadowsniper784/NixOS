{ config, pkgs, username, ... }:

{
  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    age.keyFile = "/home/${username}/.config/sops/age/keys.txt";
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    age.generateKey = true;

    secrets = {
      "ca-certificate-chain" = {
        sopsFile = ../../secrets/work.yaml;
        key = "certificate_chain";
      };
      "ca-cert2" = {
        sopsFile = ../../secrets/work.yaml;
        key = "cert2";
      };
      "ca-cert3" = {
        sopsFile = ../../secrets/work.yaml;
        key = "cert3";
      };
    };
  };

  security.pki.certificates = [
    config.sops.secrets."ca-certificate-chain".path
    config.sops.secrets."ca-cert2".path
    config.sops.secrets."ca-cert3".path
  ];
}
