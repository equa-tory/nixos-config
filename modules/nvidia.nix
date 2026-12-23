{
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia.modesetting.enable = true;
  hardware.nvidia.open = true;

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    PROTON_ENABLE_NVAPI = "1";
  };
}
