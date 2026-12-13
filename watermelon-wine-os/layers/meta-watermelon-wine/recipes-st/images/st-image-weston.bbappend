# vulkan-tools ships vulkaninfo (+ vkcube, enabled by the ST bbappend) used to
# validate the GCNano/Vivante Vulkan driver on STM32MP25.
# qtwayland + qtwayland-plugins ship the Qt6 QPA "wayland" platform plugin
# (libqwayland-egl.so + libqwayland-generic.so in /usr/lib/plugins/platforms)
# required by nano_browser and ytgst on the weston display; without it the
# apps crash with "no Qt platform plugin".
CORE_IMAGE_EXTRA_INSTALL:append = " \
    vulkan-tools \
    qtwayland \
    qtwayland-plugins \
"
# gstreamer1.0-plugins-base-opus ships libgstopus.so, the Opus element the
# seat's game audio needs: opennow-streamer's NVST transport negotiates Opus
# 48 kHz stereo on every cloud session, and layers/meta-watermelon-wine's
# plugins-base bbappend turns that feature on, so the element the feature
# builds has to be in the rootfs as well or the switch has no effect.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    gstreamer1.0-plugins-base-opus \
"
# The console needs its RAM, not the demo tooling. netdata alone costs
#   netdata.service  20 MB RSS plus /usr/libexec/netdata/plugins.d/python.d.plugin
#   19 MB of python3, and it re-reads /proc every few seconds on a 60 FPS
#   stream, which is CPU the compositor then has to skip frames around.
# ModemManager has no modem on the board. PACKAGE_EXCLUDE drops them from the
# packed rootfs; nothing in the game stack depends on them.
PACKAGE_EXCLUDE:append = " netdata modem-manager-modemsinifo "

# libsdl2-mixer ships libSDL2_mixer.so, the SDL audio playback library the games
# need for their sound effects: the engine's own default snd_sfxdevice is
# SNDDEVICE_SB (src/i_sound.c:52) and the SDL2_mixer module is what owns
# SNDDEVICE_SB (src/i_sdlsound.c:1120), the only alternative in that table being
# the pcsound module, which wants a /dev/dsp the seat does not have. The seat
# carries no libSDL2_mixer today, so without this line the engine the games run
# on is linked against a library the rootfs does not have. Its pkgconfig entry
# is the one layers/meta-watermelon-wine/recipes-graphics/libsdl/
# libsdl2-mixer_2.0.4.bbappend writes, which is what the engine's own
# PKG_CHECK_MODULES(SDLMIXER, [SDL2_mixer >= 2.0.2]) probe reads.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    libsdl2-mixer \
"

# The seat's test scripts log in as root with the empty password the
# OpenSTLinux dev image allows.  meta-st's own local.conf template carries
# empty-root-password; this build's local.conf lost it, so the root account was
# left locked (root:* in /etc/shadow) and dropbear -B had nothing to accept.
EXTRA_IMAGE_FEATURES:append = " empty-root-password"

# Root authorized key, a MAC that does not change per boot, a fixed fallback
# address and the fixed hostname: after a flash the seat is reachable without
# console work.
CORE_IMAGE_EXTRA_INSTALL:append = " seat-access"

# Weston draws the pointer from an Xcursor theme, and the image installed only
# adwaita-icon-theme-symbolic: /usr/share/icons/Adwaita had no cursors/ directory
# at all, so the seat showed no mouse arrow even after the USB pointer worked.
# OE splits the cursor images into their own package; weston-init.bbappend adds
# the /usr/share/icons/default name that libwayland-cursor falls back to.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    adwaita-icon-theme-cursors \
"

# Kodi converts its text through iconv: WCHAR_T -> UTF-32LE for the GUI, UTF-16
# for subtitles and CP437 -> UTF-8 for archive names. OE splits those modules out
# of glibc, and the image carried only ISO8859-1, so every label went through
#   GetConverter: iconv_open() for "WCHAR_T" -> "UTF-32LE" failed, errno = 22
# and the panel drew the skin with no text in it. CP437 is an alias of IBM437 in
# glibc's own gconv-modules table.
CORE_IMAGE_EXTRA_INSTALL:append = " \
    glibc-gconv-utf-16 \
    glibc-gconv-utf-32 \
    glibc-gconv-ibm437 \
"
