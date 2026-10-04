#!/bin/bash
main()
{
    local user=$(id -nu)
    if [ $(pgrep -c -u "$user" -x conky) != 0 ];  then
        /usr/bin/killall -u "$user" conky
        autostart_off
        exit 0
    fi
    if [ -f "$HOME"/.conky/conky-startup.sh ]; then
        if grep -q "conky -c" "$HOME"/.conky/conky-startup.sh 2>/dev/null; then
            launch_conky
            autostart_on
        else
            if command -v conky-manager2 >/dev/null; then
                conky-manager2 &
                exit 0
            elif command -v conky-manager >/dev/null; then
                conky-manager &
                exit 0
            fi
        fi
    else
        autostart_on
        launch_conky
    fi
}

launch_conky()
{
FILE="$HOME/.conky/conky-startup.sh"
CONKY_TEMP=$(mktemp --tmpdir=${XDG_RUNTIME_DIR:-/tmp} conky-startup.sh.XXXXXXXXXXXX)
/usr/bin/sed -e 's/^[[:space:]]*sleep.*/sleep 1s/' "$FILE" > $CONKY_TEMP
sh $CONKY_TEMP
rm $CONKY_TEMP
}

autostart_off()
{
if [ -e "$HOME"/.config/openbox/conky-status ]; then
    sed -i 's|true|false|g'  "$HOME"/.config/openbox/conky-status
else
    echo "false" > "$HOME"/.config/openbox/conky-status
fi
}

autostart_on()
{
if [ -e "$HOME"/.config/openbox/conky-status ]; then
     sed -i 's|false|true|g'  "$HOME"/.config/openbox/conky-status
else
     echo "true" > "$HOME"/.config/openbox/conky-status
fi
}

main
exit 0
