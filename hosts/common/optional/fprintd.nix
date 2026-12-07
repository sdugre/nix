{
  services.fprintd.enable = true; # finger print reader support

  security.pam.services.hyprlock = {
    fprintAuth = false; # prevent conflic with hyprlock's fingerprint support
    unixAuth = true;
  };

  systemd.services.fprintd-resume = {
    description = "Reset fprintd after resume";
    wantedBy = [
      "suspend.target"
      "hibernate.target"
      "suspend-then-hibernate.target"
    ];
    after = [
      "suspend.target"
      "hibernate.target"
      "suspend-then-hibernate.target"
    ];
    serviceConfig.Type = "oneshot";
    script = ''
      sleep 3
      systemctl kill --signal=SIGKILL fprintd.service || true
      systemctl restart fprintd.service
    '';
  };
}
