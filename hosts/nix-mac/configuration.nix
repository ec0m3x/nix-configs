# nix-darwin configuration for the MacBook (Apple Silicon).
# Apply with: darwin-rebuild switch --flake .#nix-mac
{
  inputs,
  lib,
  config,
  pkgs,
  ...
}: {
  # You can import reusable darwin modules here if you add some under modules/darwin/.
  # imports = [
  #   ./darwin-module.nix
  # ];

  nixpkgs = {
    # 'additions' is Linux-only (wolow-companion).
    # Shared Home Manager modules can use pkgs.unstable on the Mac too.
    # The Mac already uses unstable as its main package set.
    overlays = [
      inputs.self.overlays.modifications
      (_final: prev: {unstable = prev;})
    ];
    config = {
      allowUnfree = true;
    };
  };

  # Determinate verwaltet /etc/nix/nix.conf selbst und blockt nix-darwins
  # Nix-Management. Deshalb deaktivieren wir es hier. Die `settings` unten
  # werden von nix-darwin ignoriert — Substituters stattdessen in
  # /etc/nix/determinate.nix pflegen (z.B. nix-community.cachix.org).
  nix = let
    flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
  in {
    enable = false;
    settings = {
      experimental-features = "nix-command flakes";
      auto-optimise-store = true;
      flake-registry = "";
      # Workaround for https://github.com/NixOS/nix/issues/9574
      nix-path = config.nix.nixPath;
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
    channel.enable = false;
    registry = lib.mapAttrs (_: flake: {inherit flake;}) flakeInputs;
    nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
  };

  # System-wide packages available in the global profile.
  # Früher über Homebrew formulae bezogen — jetzt via Nix gepinnt.
  environment.systemPackages = with pkgs; [
    claude-code
    git
    curl
    wget
    ripgrep
    fd
    espeak-ng
    ffmpeg
    gh
    immich-cli
    iperf3
    openjdk
    php
    # Game-Streaming-Host für Moonlight. Absichtlich ohne launchd-Agent:
    # Sunshine läuft nur, wenn es von Hand mit `sunshine` gestartet wird.
    sunshine
    uv
    wakeonlan
    whisper-cpp
    xcodegen
    yt-dlp
  ];

  # Zsh shell (matches the nix-ai setup).
  programs.zsh.enable = true;

  # Configure your user. The user must already exist on the Mac; nix-darwin
  # will manage its shell and groups. Create it beforehand via
  # System Settings -> Users & Groups if it does not exist yet.
  users.users.ecomex = {
    shell = pkgs.zsh;
    home = "/Users/ecomex";
  };

  # Homebrew integration.
  # Top-level formulae via `brew leaves`, casks via `brew list --cask`.
  # `cleanup = "uninstall"` entfernt alles, was hier nicht deklariert ist —
  # beim Hinzufügen/Entfernen also die Listen pflegen.
  # Weiterhin manuell verwaltet: Orca, CuaDriver (aktualisiert
  # `hermes update`), Proton Mail Bridge und Wolow. Sie werden nicht über
  # Brew installiert.
  # Hermes: Der Cask `hermes-desktop` ist nur der signierte Setup-Launcher in
  # /Applications. Er übergibt an die eigentliche App, die `hermes update`
  # selbst unter ~/.hermes/hermes-agent/apps/desktop/release/ baut (darauf
  # zeigt das Dock). Nie `cleanup = "zap"` setzen: Der Zap des Casks löscht
  # ~/Library/Application Support/Hermes.
  homebrew = {
    enable = true;
    # `brew shellenv` in /etc/zshrc. Früher stand das in einer handgeschriebenen
    # ~/.zprofile, die Home Manager inzwischen selbst verwaltet.
    enableZshIntegration = true;
    brews = [
      "age"
      "ansible"
      "gitleaks"
      "opentofu"
      "sops"
    ];
    casks = [
      # Virtuelles Audiogerät, über das Sunshine den Systemton streamt.
      "blackhole-2ch"
      "discord"
      "dolphin"
      "google-chrome"
      "hermes-desktop"
      "microsoft-excel"
      "microsoft-powerpoint"
      "microsoft-teams"
      "minecraft"
      "moonlight"
      "nextcloud"
      "obs"
      "obsidian"
      "openwork"
      "signal"
      "sonos"
      "spotify"
      "syncthing-app"
      "tailscale-app"
      "telegram-desktop"
      "visual-studio-code"
      "warp"
      "whatsapp"
      "windows-app"
    ];
    # Mac App Store Apps. nix-darwin stellt `mas` automatisch bereit. Du musst
    # im App Store eingeloggt sein, damit `mas install` klappt. Apps, die du
    # hier entfernst, werden NICHT automatisch deinstalliert — Limitation
    # von `mas`/`brew bundle`. Manuelles Entfernen dann per
    # `mas uninstall <id>` oder über den App Store.
    masApps = {
      AusweisApp = 948660805;
      Bitwarden = 1352778147;
      "Obsidian Web Clipper" = 6720708363;
      "Return Dislikes" = 6605923430;
      Xcode = 497799835;
    };
    # Nicht mehr deklarierte Brew-Pakete bei der Aktivierung deinstallieren.
    onActivation.cleanup = "uninstall";
    # Jeder `darwin-rebuild switch` aktualisiert Homebrew und alle Formeln/Casks
    # mit (dauert länger, kann laufende Apps aktualisieren).
    onActivation.autoUpdate = true;
    onActivation.upgrade = true;
  };

  # macOS system defaults — gespiegelt vom aktuellen Live-Stand via
  # `defaults read NSGlobalDomain`, `com.apple.dock`, `com.apple.finder`
  # und `com.apple.driver.AppleBluetoothMultitouch.trackpad`.
  # Nur Optionen, die nix-darwin als typisierte Options kennt — Rest bleibt
  # auf macOS-Default (wird nicht überschrieben).
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleShowAllExtensions = true;
      NSAutomaticCapitalizationEnabled = true;
      NSAutomaticPeriodSubstitutionEnabled = true;
      NSAutomaticQuoteSubstitutionEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
      "com.apple.sound.beep.feedback" = 1; # int, 0/1
      "com.apple.springing.enabled" = true;
      "com.apple.springing.delay" = 0.5;
      "com.apple.trackpad.forceClick" = true;
    };
    dock = {
      autohide = false;
      magnification = true;
      largesize = 72;
      tilesize = 57;
      show-recents = false;
      show-process-indicators = true;
      launchanim = true;
      wvous-br-corner = 14; # 14 = Quick Note
      persistent-apps = [
        "/System/Applications/Apps.app" # App-Übersicht (Launchpad-Nachfolger seit macOS 26)
        "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        "/System/Applications/Mail.app"
        "/Applications/Orca.app"
        "/System/Applications/Reminders.app"
        "/Applications/Visual Studio Code.app"
        "/Applications/Discord.app"
        "/Applications/Spotify.app"
        "/System/Applications/Calendar.app"
        "/Applications/Sonos.app"
        "/System/Applications/Maps.app"
        "/Applications/Telegram Desktop.app"
        "/Users/ecomex/.hermes/hermes-agent/apps/desktop/release/mac-arm64/Hermes.app"
        "/Applications/Dolphin.app"
        "/Applications/Obsidian.app"
        "/Applications/WhatsApp.app"
      ];
      persistent-others = [
        "/Users/ecomex/Downloads"
      ];
    };
    finder = {
      AppleShowAllExtensions = true;
      ShowExternalHardDrivesOnDesktop = true;
      ShowHardDrivesOnDesktop = true;
      ShowMountedServersOnDesktop = true;
      ShowRemovableMediaOnDesktop = true;
      ShowPathbar = false;
      ShowStatusBar = false;
      NewWindowTarget = "Home";
      # Papierkorb-Inhalte nach 30 Tagen automatisch löschen.
      FXRemoveOldTrashItems = true;
    };
    trackpad = {
      Clicking = true;
      TrackpadRightClick = true;
      TrackpadThreeFingerDrag = false;
    };
  };

  # Automatisches Aufräumen, sonntags: 03:00 alte Nix-Generationen (als root
  # via System-Daemon), 03:30 Caches (als User, siehe mac-cleanup unten).
  # Schläft der Mac zur geplanten Zeit, holt launchd den Lauf beim Aufwachen
  # nach. Ist er ausgeschaltet, fällt dieser Durchlauf aus.
  launchd.daemons.nix-gc = {
    script = ''
      exec /nix/var/nix/profiles/default/bin/nix-collect-garbage --delete-older-than 7d
    '';
    serviceConfig = {
      RunAtLoad = false;
      StartCalendarInterval = [
        {
          Weekday = 0;
          Hour = 3;
          Minute = 0;
        }
      ];
      StandardOutPath = "/var/log/nix-gc.log";
      StandardErrorPath = "/var/log/nix-gc.log";
    };
  };

  # Caches, die sich von selbst wieder aufbauen. Persönliche Daten und
  # App-Caches laufender Apps (Spotify, Discord, VS Code) fasst der Job nicht an.
  launchd.user.agents.mac-cleanup = {
    # Kein `path = [...]`: Das ersetzt den PATH komplett, dann fehlen
    # find, df, rm usw. Deshalb uv mit vollem Pfad.
    script = ''
      echo "== $(date '+%Y-%m-%d %H:%M') mac-cleanup"

      /opt/homebrew/bin/brew cleanup --prune=all
      ${pkgs.uv}/bin/uv cache prune
      # Entspricht `npm cache clean --force`, ohne vom npm aus Hermes abzuhängen.
      rm -rf "$HOME/.npm/_cacache"

      derived="$HOME/Library/Developer/Xcode/DerivedData"
      if [ -d "$derived" ]; then
        find "$derived" -mindepth 1 -maxdepth 1 -mtime +14 -exec rm -rf {} +
      fi

      for cache in pip node-gyp electron; do
        dir="$HOME/Library/Caches/$cache"
        [ -d "$dir" ] || continue
        find "$dir" -mindepth 1 -type f -mtime +30 -delete
        find "$dir" -mindepth 1 -type d -empty -delete
      done

      free_kb=$(df -k /System/Volumes/Data | awk 'NR==2{print $4}')
      echo "frei danach: $((free_kb / 1048576)) GB"
    '';
    serviceConfig = {
      RunAtLoad = false;
      StartCalendarInterval = [
        {
          Weekday = 0;
          Hour = 3;
          Minute = 30;
        }
      ];
      StandardOutPath = "/Users/ecomex/Library/Logs/mac-cleanup.log";
      StandardErrorPath = "/Users/ecomex/Library/Logs/mac-cleanup.log";
    };
  };

  # Tägliche Mitteilung, wenn weniger als 25 GB frei sind. Große Altlasten
  # (Backups, VM-Images) werden bewusst nicht automatisch gelöscht.
  launchd.user.agents.disk-space-warning = {
    script = ''
      threshold_gb=25
      free_kb=$(df -k /System/Volumes/Data | awk 'NR==2{print $4}')
      free_gb=$((free_kb / 1048576))
      if [ "$free_gb" -lt "$threshold_gb" ]; then
        /usr/bin/osascript -e "display notification \"Nur noch $free_gb GB frei. Zeit zum Aufräumen.\" with title \"Speicherplatz knapp\""
      fi
    '';
    serviceConfig = {
      RunAtLoad = true;
      StartCalendarInterval = [
        {
          Hour = 12;
          Minute = 0;
        }
      ];
    };
  };

  # WLAN automatisch deaktivieren, wenn Ethernet die Default-Route ist,
  # und aktivieren, wenn kein Ethernet vorliegt. Pollt alle 15 s die Route.
  # macOS hat dafür keine eingebaute Option; das Script umgeht das.
  launchd.daemons.eth-wifi-switch = {
    script = ''
      wifi_dev=$(
        networksetup -listallhardwareports |
          awk '/^Hardware Port: (Wi-Fi|AirPort)$/{getline; print $2; exit}'
      )
      if [ -z "$wifi_dev" ]; then
        echo "Wi-Fi device not found; leaving its state unchanged" >&2
        exit 0
      fi

      default_if=$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')
      if [ -z "$default_if" ] || [ "$default_if" = "$wifi_dev" ]; then
        networksetup -setairportpower "$wifi_dev" on
      else
        networksetup -setairportpower "$wifi_dev" off
      fi
    '';
    serviceConfig = {
      RunAtLoad = true;
      StartInterval = 15;
      StandardOutPath = "/var/log/eth-wifi-switch.log";
      StandardErrorPath = "/var/log/eth-wifi-switch.log";
    };
  };

  # Used by nix-darwin to know whether this is the first activation.
  # https://github.com/LnL/nix-darwin/blob/master/docs/index.md
  system.primaryUser = "ecomex";
  system.stateVersion = 6;
}
