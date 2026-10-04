#!/bin/bash

CURRENT_ICON=$(gsettings get org.gnome.desktop.interface icon-theme | tr -d "'")
ICON_LIST=$(echo $CURRENT_ICON; find /usr/share/icons "$HOME/.icons" -mindepth 1 -maxdepth 1 -type d -exec test -f "{}/icon-theme.cache" \; -print 2>/dev/null | sort | xargs -n1 basename)

if [ -z "$ICON_LIST" ]; then
    yad --error --title="No Icon Themes Found" --text="No valid icon themes were found in /usr/share/icons. or ~/.icons." --center
    exit 1
fi

ICONS_COMBO=$(printf "!%s" $ICON_LIST)
ICONS_COMBO=${ICONS_COMBO:1}

OUTPUT=$(yad --form \
    --title="Select Icon Theme" \
    --text="Choose an icon theme to apply:" \
    --field="Icon Theme:CB" "$ICONS_COMBO" \
    --center --button="Refresh local icons!gtk-refresh:2" --button="Cancel!gtk-cancel:1" --button="OK!gtk-ok:0")

BUTTON=$?

if [ $BUTTON -eq 1 ]; then
    exit 0
fi

if [ $BUTTON -eq 2 ]; then
    find "$HOME/.icons" -mindepth 1 -maxdepth 1 -type d | while read -r ICONDIR; do
        gtk-update-icon-cache -f -t "$ICONDIR" 2>/dev/null
    done
    yad --info --title="Done" \
        --text="Local icon cache refreshed successfully.\n\nYou can now re-run this tool to apply a icon theme." --center
    exit 0
fi

if [ -z "$OUTPUT" ]; then
    exit 0
fi

ICON_THEME="${OUTPUT%|}"

dconf write /org/gnome/desktop/interface/icon-theme "'$ICON_THEME'"

GTK2_FILE="$HOME/.gtkrc-2.0"
if grep -q '^gtk-icon-theme-name=' "$GTK2_FILE" 2>/dev/null; then
    sed -i "s#^gtk-icon-theme-name=.*#gtk-icon-theme-name=\"$ICON_THEME\"#" "$GTK2_FILE"
else
    echo "gtk-icon-theme-name=\"$ICON_THEME\"" >> "$GTK2_FILE"
fi

GTK3_FILE="$HOME/.config/gtk-3.0/settings.ini"
mkdir -p "$(dirname "$GTK3_FILE")"

if ! grep -q '^\[Settings\]' "$GTK3_FILE" 2>/dev/null; then
    echo "[Settings]" > "$GTK3_FILE"
fi

if grep -q '^gtk-icon-theme-name=' "$GTK3_FILE" 2>/dev/null; then
    sed -i "s#^gtk-icon-theme-name=.*#gtk-icon-theme-name=$ICON_THEME#" "$GTK3_FILE"
else
    echo "gtk-icon-theme-name=$ICON_THEME" >> "$GTK3_FILE"
fi

XSET_FILE="$HOME/.config/xsettingsd/xsettingsd.conf"
mkdir -p "$(dirname "$XSET_FILE")"
if grep -q '^Net/IconThemeName' "$XSET_FILE" 2>/dev/null; then
    sed -i "s#^Net/IconThemeName.*#Net/IconThemeName \"$ICON_THEME\"#" "$XSET_FILE"
else
    echo "Net/IconThemeName \"$ICON_THEME\"" >> "$XSET_FILE"
fi

if pgrep -x xsettingsd >/dev/null; then
    killall -s HUP xsettingsd
fi

yad --info --title="Icon Theme Applied" \
    --text="Icon theme has been changed to '$ICON_THEME' successfully.\n\nSome applications may need to be restarted or you may need to log out and back in for the changes to fully apply." \
    --center
