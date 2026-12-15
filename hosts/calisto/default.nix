# Office laptop: AMD, NVMe (whole disk). Logins come from the company FreeIPA (imai),
# reachable only through netbird; joining the domain is a manual step (README).
{
  lib,
  options,
  pkgs,
  user,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
  ];

  security.ipa = {
    enable = true;
    server = "imai.internal.geterr.tec.br";
    domain = "internal.geterr.tec.br";
    realm = "INTERNAL.GETERR.TEC.BR";
    basedn = "dc=internal,dc=geterr,dc=tec,dc=br";
    # Committed, since imai is only reachable over netbird, which the installer doesn't have
    certificate = pkgs.writeText "ipa-ca.crt" (builtins.readFile ./ipa-ca.crt);
    useAsTimeserver = false; # public NTP keeps the clock right before netbird is up
  };
  # useAsTimeserver = false still defines an empty list, which drops NixOS's default pool
  networking.timeServers = options.networking.timeServers.default;
  networking.domain = "internal.geterr.tec.br";

  # netbird's DNS CNAMEs imai.internal to imai.tunnel, which has no HTTP/ principal in IPA
  environment.etc."krb5.conf".text = lib.mkAfter ''
    [libdefaults]
     dns_canonicalize_hostname = false
  '';

  # sudo rules come from IPA
  security.sudo.package = pkgs.sudo.override { withSssd = true; };
  system.nssDatabases.sudoers = [ "sss" ];
  # IPA hostgroups reach sudo as netgroups, and nssDatabases has no netgroup option
  environment.etc."nsswitch.conf".text = lib.mkAfter "netgroup: sss\n";
  # IPA matches hosts by FQDN; without this sudo only compares the short hostname
  security.sudo.extraConfig = "Defaults fqdn";

  # The IPA user's home is created on first login
  security.pam.services.login.makeHomeDir = true;

  # The desktop user lives in IPA: no local account, but Home Manager needs its home
  users.users.${user} = {
    enable = false;
    isNormalUser = true;
  };
  users.groups = {
    docker.members = [ user ];
    networkmanager.members = [ user ];
  };

  # Brazilian ABNT2, as in hyprland.lua
  services.xserver.xkb = {
    layout = "br";
    model = "abnt2";
  };
}
