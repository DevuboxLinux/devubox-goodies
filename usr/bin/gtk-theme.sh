#!/bin/bash

CURRENT_THEME=$(gsettings get org.gnome.desktop.interface gtk-theme | tr -d "'")
THEME_LIST=$(echo $CURRENT_THEME; find /usr/share/themes "$HOME/.themes" -mindepth 1 -maxdepth 1 -type d -exec test -d "{}/gtk-3.0" \; -print 2>/dev/null | sort | xargs -n1 basename)

if [ -z "$THEME_LIST" ]; then
    yad --error --title="No GTK Themes Found" --text="No valid GTK themes were found in /usr/share/themes. or ~/.themes." --center
    exit 1
fi

THEMES_COMBO=$(printf "!%s" $THEME_LIST)
THEMES_COMBO=${THEMES_COMBO:1}

OUTPUT=$(yad --form \
    --title="Select GTK Theme" \
    --text="Choose a GTK theme and dark mode preference to apply:" \
    --field="Theme:CB" "$THEMES_COMBO" \
    --field="Dark Variant:CHK" "FALSE" \
    --center --button="Cancel!gtk-cancel:1" --button="OK!gtk-ok:0")

if [ $? -ne 0 ] || [ -z "$OUTPUT" ]; then
    exit 0
fi

THEME=$(echo "$OUTPUT" | cut -d'|' -f1)
DARKMODE=$(echo "$OUTPUT" | cut -d'|' -f2)

THEME="${THEME%|}"

dconf write /org/gnome/desktop/interface/gtk-theme "'$THEME'"

if [ "$DARKMODE" = "TRUE" ]; then
    dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"
else
    dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'"
fi

GTK2_FILE="$HOME/.gtkrc-2.0"
if grep -q '^gtk-theme-name=' "$GTK2_FILE" 2>/dev/null; then
    sed -i "s#^gtk-theme-name=.*#gtk-theme-name=\"$THEME\"#" "$GTK2_FILE"
else
    echo "gtk-theme-name=\"$THEME\"" >> "$GTK2_FILE"
fi

GTK3_FILE="$HOME/.config/gtk-3.0/settings.ini"
mkdir -p "$(dirname "$GTK3_FILE")"

if ! grep -q '^\[Settings\]' "$GTK3_FILE" 2>/dev/null; then
    echo "[Settings]" > "$GTK3_FILE"
fi

if grep -q '^gtk-theme-name=' "$GTK3_FILE" 2>/dev/null; then
    sed -i "s#^gtk-theme-name=.*#gtk-theme-name=$THEME#" "$GTK3_FILE"
else
    echo "gtk-theme-name=$THEME" >> "$GTK3_FILE"
fi

if grep -q '^gtk-application-prefer-dark-theme=' "$GTK3_FILE" 2>/dev/null; then
    sed -i "s#^gtk-application-prefer-dark-theme=.*#gtk-application-prefer-dark-theme=$( [ "$DARKMODE" = "TRUE" ] && echo 1 || echo 0 )#" "$GTK3_FILE"
else
    echo "gtk-application-prefer-dark-theme=$( [ "$DARKMODE" = "TRUE" ] && echo 1 || echo 0 )" >> "$GTK3_FILE"
fi

XSET_FILE="$HOME/.config/xsettingsd/xsettingsd.conf"
mkdir -p "$(dirname "$XSET_FILE")"
if grep -q '^Net/ThemeName' "$XSET_FILE" 2>/dev/null; then
    sed -i "s#^Net/ThemeName.*#Net/ThemeName \"$THEME\"#" "$XSET_FILE"
else
    echo "Net/ThemeName \"$THEME\"" >> "$XSET_FILE"
fi

if pgrep -x xsettingsd >/dev/null; then
    killall -s HUP xsettingsd
fi

MODE_TEXT=$([ "$DARKMODE" = "TRUE" ] && echo "dark" || echo "light")
yad --info --title="GTK Theme Applied" --text="GTK theme changed to '$THEME' ($MODE_TEXT mode) successfully.\n\nSome applications may need to be restarted or you may need to log out and back in for the changes to fully apply." --center
