{ ... }:

{
  xdg.configFile."kitty/kitty.conf".text = ''
    # Font Configuration
    font_family JetBrainsMono Nerd Font
    font_size 12.0

    # Window Configuration
    window_padding_width 12
    background_opacity 1.0
    background_blur 32
    hide_window_decorations yes

    # Cursor Configuration
    cursor_shape block
    cursor_blink_interval 1

    # Scrollback
    scrollback_lines 3000

    # Terminal features
    copy_on_select yes
    strip_trailing_spaces smart
    enable_audio_bell no

    # Key bindings
    map ctrl+shift+n new_window
    map ctrl+t new_tab
    map ctrl+plus change_font_size all +1.0
    map ctrl+minus change_font_size all -1.0
    map ctrl+0 change_font_size all 0

    # Tab configuration
    tab_bar_edge top
    tab_bar_style powerline
    tab_powerline_style slanted
    tab_bar_align left
    tab_bar_min_tabs 2
    tab_bar_margin_height 2.5 1.5
    tab_activity_symbol " ● "
    tab_title_template "{fmt.fg.red}{bell_symbol}{activity_symbol}{fmt.fg.tab}{title[:30]}{title[30:] and '…'} [{index}]"
    active_tab_title_template "{fmt.fg.red}{bell_symbol}{activity_symbol}{fmt.fg.tab}{title[:30]}{title[30:] and '…'} [{index}]"
    active_tab_font_style bold
    inactive_tab_font_style normal

    # Shell integration
    shell_integration enabled

    # Colors (Catppuccin Mocha)
    foreground #cdd6f4
    background #1e1e2e
    cursor #cba6f7
    cursor_text_color #1e1e2e
    selection_foreground #cdd6f4
    selection_background #45475a
    url_color #cba6f7
    active_border_color #cba6f7
    inactive_border_color #1e1e2e

    tab_bar_background #1e1e2e
    tab_bar_margin_color #1e1e2e
    active_tab_foreground #181825
    active_tab_background #cba6f7
    inactive_tab_foreground #cdd6f4
    inactive_tab_background #1e1e2e

    color0 #45475a
    color1 #f38ba8
    color2 #a6e3a1
    color3 #f9e2af
    color4 #89b4fa
    color5 #f5c2e7
    color6 #94e2d5
    color7 #bac2de
    color8 #585b70
    color9 #f38ba8
    color10 #a6e3a1
    color11 #f9e2af
    color12 #89b4fa
    color13 #f5c2e7
    color14 #94e2d5
    color15 #a6adc8
  '';
}
