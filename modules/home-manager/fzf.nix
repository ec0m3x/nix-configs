{options, ...}: let
  changeDirWidget.options = ["--preview 'tree -C {} | head -200'"];
  fileWidget = {
    command = "rg --files";
    options = [
      "--preview 'bat -n --color=always {}'"
      "--bind 'ctrl-/:change-preview-window(down|hidden|)'"
    ];
  };

  # Home Manager 26.05 verwendet noch die flachen Widget-Optionen.
  widgetSettings =
    if options.programs.fzf ? fileWidget
    then {inherit changeDirWidget fileWidget;}
    else {
      changeDirWidgetOptions = changeDirWidget.options;
      fileWidgetCommand = fileWidget.command;
      fileWidgetOptions = fileWidget.options;
    };
in {
  programs.fzf =
    {
      enable = true;
      enableZshIntegration = true;

      defaultCommand = "rg --files";
      defaultOptions = [
        "--height 90%"
        "--border"
      ];

      tmux.enableShellIntegration = true;
    }
    // widgetSettings;
}
