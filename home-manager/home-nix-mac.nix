# Host-spezifische Home-Config für nix-mac (nix-darwin, aarch64-darwin).
# Importiert die gemeinsame Basis (`home.nix`). Mac-spezifische Ergänzungen
# (andere Module, Pakete, programme.*-Optionen) hier pflegen.
{inputs, ...}: {
  imports = [
    ./home.nix
    inputs.self.homeManagerModules.codex
  ];

  # Homelab-Aliase deaktiviert, solange hl01 offline ist. Bei Rückkehr der
  # Hosts einfach wieder einkommentieren.
  # programs.zsh.shellAliases = {
  #   deploy-homelab = "ssh -t hl01 'cd /home/ecomex/nix-configs && ./scripts/deploy-homelab.sh'";
  #   cleanup-homelab = "ssh -t hl01 'cd /home/ecomex/nix-configs && ./scripts/cleanup-homelab.sh'";
  # };
}
