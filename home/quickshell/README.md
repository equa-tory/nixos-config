# Torii Quickshell

Home Manager links this directory and `home/torii` from the `nixos-config` checkout into `~/.config`. Keep the checkout at `~/nixos-config` and apply the NixOS configuration to install Quickshell and its dependencies after a reinstall.

For Bluetooth devices shared with Windows on the same computer, mount the Windows system drive and open **Launcher → Setup → Bluetooth → Sync pairing from Windows**. The tool matches paired devices and Bluetooth adapters, copies Windows classic Bluetooth pairing keys to Linux, backs up changed Linux records, and restarts Bluetooth. It asks for the administrator password. Pair the device in both operating systems first. Bluetooth Low Energy-only pairings are not supported. Re-pairing in either system can change its key; run the sync again after pairing in Windows.
