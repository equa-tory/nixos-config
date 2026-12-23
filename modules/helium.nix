{ username, ... }:

{
  systemd.tmpfiles.rules = [
    "d /etc/chromium/policies/managed 0755 root root -"
    "L+ /etc/chromium/policies/managed/torii-theme.json - - - - /home/${username}/.local/state/torii/theme/helium-policy.json"
  ];
}
