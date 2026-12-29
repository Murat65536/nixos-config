# Notifies when the battery drops to 20% and again at 10%.
{ ... }:

{
  services.batsignal = {
    enable = true;
    extraArgs = [
      "-w"
      "20"
      "-c"
      "10"
      "-d" # no separate "danger" level
      "0"
    ];
  };
}
