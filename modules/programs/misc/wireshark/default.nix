{pkgs, username,...}: {
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark; # otherwise you get the CLI version
    usbmon.enable = true; # enable USB capture
    dumpcap.enable = true; # enable network capture
};

# Add your user account to the Wireshark group
users.groups.wireshark.members = [ username ];

}
