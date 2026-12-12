_:

# Default applications (~/.config/mimeapps.list), managed declaratively.
#
# Why: several apps advertise handlers for common types in their .desktop file
# (ChatGPT claims http/https, Wine claims text/html and text/plain). An
# imperative mimeapps.list pointing at a stale name (`zen.desktop` instead of
# `zen-beta.desktop`) silently fell through to them. Owning the file here keeps
# the choice stable; apps can no longer rewrite it, so any handler an app used
# to register for itself must be listed below.
{
  # Web types and http/https go to Zen; the Zen module derives the desktop
  # file name from the variant (beta → zen-beta.desktop) and sets $BROWSER.
  programs.zen-browser.setAsDefaultBrowser = true;

  xdg.mimeApps = {
    enable = true;
    # Plain assignments win over the Zen module's mkDefault values.
    defaultApplications = {
      "x-scheme-handler/mailto" = "thunderbird.desktop";
      "text/plain" = "org.kde.kate.desktop";
      "x-scheme-handler/magnet" = "motrix.desktop";
      "x-scheme-handler/heroic" = "com.heroicgameslauncher.hgl.desktop";
    };
  };
}
