#!/bin/bash

CURRENT_FONT=$(gsettings get org.gnome.desktop.interface monospace-font-name | tr -d "'")
[ -z "$CURRENT_FONT" ] && CURRENT_FONT="Sans 10"

FONT_THEME=$(yad --font --title="Select Monospace Font" --text="Choose a monospace font for the system theme:" --center --fontname="$CURRENT_FONT")
if [ $? -ne 0 ] || [ -z "$FONT_THEME" ]; then
    exit 0
fi

gsettings set org.gnome.desktop.interface monospace-font-name "$FONT_THEME"

XSET_FILE="$HOME/.config/xsettingsd/xsettingsd.conf"
mkdir -p "$(dirname "$XSET_FILE")"
if grep -q '^Gtk/MonospaceFontName' "$XSET_FILE" 2>/dev/null; then
    sed -i "s|^Gtk/MonospaceFontName.*|Gtk/MonospaceFontName \"$FONT_THEME\"|" "$XSET_FILE"
else
    echo "Gtk/MonospaceFontName \"$FONT_THEME\"" >> "$XSET_FILE"
fi

if pgrep -x xsettingsd >/dev/null; then
    killall -s HUP xsettingsd
fi

yad --info --title="Monospace Font Applied" \
    --text="Monospace font theme has been changed to '$FONT_THEME' successfully.\n\nSome applications may need to be restarted or you may need to log out and back in for the changes to fully apply." \
    --center
