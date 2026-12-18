{ username, ... }:

{
  systemd.tmpfiles.rules = [
    "d /home/${username}/.local/share/steam-prefixes 0755 ${username} users -"
    "d /home/${username}/.local/share/steam-prefixes/ssd02 0755 ${username} users -"
    "d /home/${username}/.local/share/steam-prefixes/hdd01 0755 ${username} users -"
    "d /home/${username}/.local/share/steam-prefixes/hdd02 0755 ${username} users -"
  ];

  fileSystems =
    let
      prefix = name: disk: {
        device = "/home/${username}/.local/share/steam-prefixes/${name}";
        fsType = "none";
        options = [
          "bind"
          "nofail"
          "x-systemd.requires-mounts-for=${disk}"
          "x-systemd.requires=systemd-tmpfiles-setup.service"
          "x-systemd.before=greetd.service"
        ];
      };
    in {
      "/mnt/ssd02/Games_SSD/SteamLibrary/steamapps/compatdata" =
        prefix "ssd02" "/mnt/ssd02";

      "/mnt/hdd01/Programs_D/Steam/steamapps/compatdata" =
        prefix "hdd01" "/mnt/hdd01";

      "/mnt/hdd02/Games_E/SteamLibrary/steamapps/compatdata" =
        prefix "hdd02" "/mnt/hdd02";
    };
}
