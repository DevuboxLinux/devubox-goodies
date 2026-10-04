#!/bin/bash

CURRENT_CURSOR=$(gsettings get org.gnome.desktop.interface cursor-theme | tr -d "'")
CURSOR_LIST=$(echo $CURRENT_CURSOR; find /usr/share/icons "$HOME/.icons" -mindepth 1 -maxdepth 1 -type d -exec test -d "{}/cursors" \; -print 2>/dev/null | sort | xargs -n1 basename)

if [ -z "$CURSOR_LIST" ]; then
    yad --error --title="No Cursor Themes Found" --text="No valid cursor themes were found in /usr/share/icons or ~/.icons." --center
    exit 1
fi

CURSOR_COMBO=$(printf "!%s" $CURSOR_LIST)
CURSOR_COMBO=${CURSOR_COMBO:1}

OUTPUT=$(yad --form \
    --title="Select Cursor Theme" \
    --text="Choose a cursor theme to apply:" \
    --field="Cursor Theme:CB" "$CURSOR_COMBO" \
    --center --button="Cancel!gtk-cancel:1" --button="OK!gtk-ok:0")

if [ $? -ne 0 ] || [ -z "$OUTPUT" ]; then
    exit 0
fi

CURSOR_THEME="${OUTPUT%|}"


dconf write /org/gnome/desktop/interface/cursor-theme "'$CURSOR_THEME'"


GTK2_FILE="$HOME/.gtkrc-2.0"
if grep -q '^gtk-cursor-theme-name=' "$GTK2_FILE" 2>/dev/null; then
    sed -i "s#^gtk-cursor-theme-name=.*#gtk-cursor-theme-name=\"$CURSOR_THEME\"#" "$GTK2_FILE"
else
    echo "gtk-theme-name=\"$THEME\"" >> "$GTK2_FILE"
fi

GTK3_FILE="$HOME/.config/gtk-3.0/settings.ini"
mkdir -p "$(dirname "$GTK3_FILE")"

if ! grep -q '^\[Settings\]' "$GTK3_FILE" 2>/dev/null; then
    echo "[Settings]" > "$GTK3_FILE"
fi

if grep -q '^gtk-theme-name=' "$GTK3_FILE" 2>/dev/null; then
    sed -i "s#^gtk-cursor-theme-name=.*#gtk-cursor-theme-name=$CURSOR_THEME#" "$GTK3_FILE"
else
    echo "gtk-cursor-theme-name=$CURSOR_THEME" >> "$GTK3_FILE"
fi

XSET_FILE="$HOME/.config/xsettingsd/xsettingsd.conf"
mkdir -p "$(dirname "$XSET_FILE")"
if grep -q '^Gtk/CursorThemeName' "$XSET_FILE" 2>/dev/null; then
    sed -i "s|^Gtk/CursorThemeName.*|Gtk/CursorThemeName \"$CURSOR_THEME\"|" "$XSET_FILE"
else
    echo "Gtk/CursorThemeName \"$CURSOR_THEME\"" >> "$XSET_FILE"
fi

ICONDEF="$HOME/.icons/default/index.theme"
if [ -f "$ICONDEF" ] && grep -q '^Inherits=' "$ICONDEF"; then
    sed -i "s|^Inherits=.*|Inherits=$CURSOR_THEME|" "$ICONDEF"
fi

XRES="$HOME/.Xresources"
if [ -f "$XRES" ] && grep -q '^Xcursor.theme:' "$XRES"; then
    sed -i "s|^Xcursor.theme:.*|Xcursor.theme: $CURSOR_THEME|" "$XRES"
fi

if pgrep -x xsettingsd >/dev/null; then
    killall -s HUP xsettingsd
fi

yad --info --title="Cursor Theme Applied" \
    --text="Cursor theme has been changed to '$CURSOR_THEME' successfully.\n\nSome applications may need to be restarted or you may need to log out and back in for the changes to fully apply." --center
