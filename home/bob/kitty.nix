{ ... }:

{
  xdg.configFile."kitty/kitty.conf".text = ''
    # Font Configuration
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

    # Colors (Everforest)
    foreground #d3c6aa
    background #2d353b
    cursor #a7c080
    cursor_text_color #232a2e
    selection_foreground #232a2e
    selection_background #7fbbb3
    url_color #a7c080
    active_border_color #a7c080
    inactive_border_color #2d353b

    tab_bar_background #2d353b
    tab_bar_margin_color #2d353b
    active_tab_foreground #232a2e
    active_tab_background #a7c080
    inactive_tab_foreground #d3c6aa
    inactive_tab_background #2d353b

    color0 #232a2e
    color1 #dc7763
    color2 #67c060
    color3 #f0dd6b
    color4 #99b66d
    color5 #6c8446
    color6 #a7c080
    color7 #c4c9bd
    color8 #595c53
    color9 #ffaf9f
    color10 #9ce695
    color11 #fff2a5
    color12 #bbd397
    color13 #e2f9bf
    color14 #f0ffd8
    color15 #fcfff8
  '';
}
