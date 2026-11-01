#!/bin/sh

sleep 3s
killall -u $(id -nu) conky 2>/dev/null
cd "$HOME/.conky/Devubox-Dark"
conky -c "$HOME/.conky/Devubox-Dark/conkyrc" &
exit 0
