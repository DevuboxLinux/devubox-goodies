#!/bin/bash

CURRENT_FONT=$(gsettings get org.gnome.desktop.interface font-name | tr -d "'")
[ -z "$CURRENT_FONT" ] && CURRENT_FONT="Sans 10"

FONT_THEME=$(yad --font --title="Select Font" --text="Choose a font for the system theme:" --center --fontname="$CURRENT_FONT")
if [ $? -ne 0 ] || [ -z "$FONT_THEME" ]; then
    exit 0
fi

gsettings set org.gnome.desktop.interface font-name "$FONT_THEME"

GTK2_FILE="$HOME/.gtkrc-2.0"
if [ -f "$GTK2_FILE" ]; then
    sed -i "s/^gtk-font-name=.*$/gtk-font-name=\"$FONT_THEME\"/" "$GTK2_FILE"
else
    echo "gtk-font-name=\"$FONT_THEME\"" > "$GTK2_FILE"
fi
GTK3_FILE="$HOME/.config/gtk-3.0/settings.ini"
mkdir -p "$(dirname "$GTK3_FILE")"
if grep -q "^gtk-font-name=" "$GTK3_FILE" 2>/dev/null; then
    sed -i "s/^gtk-font-name=.*/gtk-font-name=$FONT_THEME/" "$GTK3_FILE"
else
    echo -e "[Settings]\ngtk-font-name=$FONT_THEME" > "$GTK3_FILE"
fi
XSET_FILE="$HOME/.config/xsettingsd/xsettingsd.conf"
mkdir -p "$(dirname "$XSET_FILE")"
if grep -q '^Gtk/FontName' "$XSET_FILE" 2>/dev/null; then
    sed -i "s|^Gtk/FontName.*|Gtk/FontName \"$FONT_THEME\"|" "$XSET_FILE"
else
    echo "Gtk/FontName \"$FONT_THEME\"" >> "$XSET_FILE"
fi

if pgrep -x xsettingsd >/dev/null; then
    killall -s HUP xsettingsd
fi

yad --info --title="Font Applied" \
    --text="Font theme has been changed to '$FONT_THEME' successfully.\n\nSome applications may need to be restarted or you may need to log out and back in for the changes to fully apply." \
    --center
