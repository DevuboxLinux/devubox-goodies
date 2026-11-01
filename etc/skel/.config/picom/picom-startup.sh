#!/bin/sh

CONFIG="$HOME/.config/picom.conf"

use_xrender() {
    printf '%s\n' "$1"
    printf '%s\n' "Using Picom xrender backend (vsync disabled)."
    pkill -u "$(id -u)" -x picom 2>/dev/null || :
    picom --daemon --backend=xrender --no-vsync --config "$CONFIG"
}

if ! command -v picom >/dev/null 2>&1; then
    printf '%s\n' "picom was not found in PATH." >&2
    exit 1
fi

if command -v glxinfo >/dev/null 2>&1; then
    GLX_INFO=$(LC_ALL=C glxinfo -B 2>/dev/null) || GLX_INFO=
else
    GLX_INFO=
fi

GL_RENDERER=$(printf '%s\n' "$GLX_INFO" |
    sed -n 's/^[[:space:]]*OpenGL renderer string:[[:space:]]*//p' | sed -n '1p')
DIRECT_RENDERING=$(printf '%s\n' "$GLX_INFO" |
    sed -n 's/^[[:space:]]*direct rendering:[[:space:]]*//p' | sed -n '1p')

if command -v lspci >/dev/null 2>&1; then
    GPU_INFO=$(LC_ALL=C lspci -nn 2>/dev/null |
        sed -n '/VGA compatible controller\|3D controller\|Display controller/p')
else
    GPU_INFO=
fi

INFO="$GL_RENDERER $GPU_INFO"

if [ -z "$GL_RENDERER" ]; then
    use_xrender "No OpenGL renderer detected; hardware acceleration is unavailable or could not be queried."
    exit $?
fi

if [ "$DIRECT_RENDERING" = "No" ]; then
    use_xrender "Indirect OpenGL rendering detected ($GL_RENDERER)."
    exit $?
fi

if printf '%s\n' "$INFO" | grep -qiE \
    'llvmpipe|softpipe|swrast|software rasterizer|swiftshader|virtualbox|vbox|vmware|vmsvga|qxl|virtio|bochs|microsoft basic display|red hat, inc. virtio'; then
    use_xrender "Software rendering or a virtual display adapter detected ($GL_RENDERER)."
    exit $?
fi

if printf '%s\n' "$INFO" | grep -qiE \
    'intel.*(gma|hd graphics (2000|3000))|gma [0-9]|powervr|via.*(chrome|s3g)|silicon integrated systems|matrox|aspeed|trident|cirrus logic|savage|voodoo|radeon (x[0-9]|hd [1-4][0-9]{3}|[23][0-9]{2,3})|geforce (fx|[6-8][0-9]{2,3}|9[0-9]{3}|go)'; then
    use_xrender "A legacy or low-capability GPU was detected ($GL_RENDERER)."
    exit $?
fi

printf '%s\n' "Detected GPU: ${GPU_INFO:-unknown}" \
    "OpenGL renderer: $GL_RENDERER" \
    "Using Picom GLX backend (vsync enabled)."
pkill -u "$(id -u)" -x picom 2>/dev/null || :
picom --daemon --config "$CONFIG"