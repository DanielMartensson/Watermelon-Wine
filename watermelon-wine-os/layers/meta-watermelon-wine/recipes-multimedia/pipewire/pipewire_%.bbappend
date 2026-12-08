# STM32MP25-DK audio: this board's I2S -> HDMI link only clocks correctly at
# the 48 kHz family.  meta-st's pipewire bbappend adds 44100 to
# default.clock.allowed-rates, so when a client opens a 44.1 kHz stream
# PipeWire settles the whole graph on 44100 and the HDMI DMA then runs about
# 2.6x too fast: the speaker output is a garbled buzz, not the sound.
# Measured on the seat with Kodi's GUI sounds: graph at 44100 -> noise,
# graph at 48000 -> clean.  Keep the graph at 48000 and let PipeWire resample
# 44.1 kHz streams.  (This layer has priority 9, meta-st 5, so this sed runs
# after meta-st's.)
#
# The seat's weston user session runs with XDG_RUNTIME_DIR=/home/weston, but
# PipeWire and pipewire-pulse live in /run/user/1000, the runtime dir logind
# created for the same user.  ALSA's pipewire plugin and libpulse look for the
# sockets under XDG_RUNTIME_DIR, so inside the session they failed with
# "Host is down" and clients fell back to the raw hw PCM, which then fought
# PipeWire over the card (endless snd_pcm_writei -EIO).  Expose the sockets by
# their well-known names in the session runtime dir instead of moving weston's
# XDG_RUNTIME_DIR, because weston.socket and weston-start expect
# /home/weston.

do_install:append() {
    sed -i 's/^[[:space:]]*default\.clock\.allowed-rates.*/    default.clock.allowed-rates = [ 48000 ]/' \
        "${D}${sysconfdir}/pipewire/pipewire.conf"

    install -d "${D}${sysconfdir}/tmpfiles.d"
    printf '%s\n' \
        'd /home/weston/pulse 0755 weston weston -' \
        'L+ /home/weston/pipewire-0 - - - - /run/user/1000/pipewire-0' \
        'L+ /home/weston/pipewire-0-manager - - - - /run/user/1000/pipewire-0-manager' \
        'L+ /home/weston/pulse/native - - - - /run/user/1000/pulse/native' \
        > "${D}${sysconfdir}/tmpfiles.d/watermelon-seat-pipewire.conf"
}

FILES:${PN} += "${sysconfdir}/tmpfiles.d/watermelon-seat-pipewire.conf"

# pcm.!default in asound.conf is "type pipewire" now, so the ALSA side of
# PipeWire has to be in the image. Under scarthgap that came from alsa-plugins'
# own subpackage, alsa-plugins-pipewire. Wrynose moved alsa-plugins into oe-core
# at 1.2.12, and that version has no PipeWire plugin at all: its PACKAGECONFIG
# offers aaf, jack, libav, maemo, pulseaudio, samplerate and speexdsp and nothing
# else, so the name has no provider any more and the whole libsdl2-mixer chain
# drops out of the image with it. The two modules this needs,
# /usr/lib/alsa-lib/libasound_module_pcm_pipewire.so and
# ..._ctl_pipewire.so, ship in this recipe's own pipewire-alsa package, which the
# "alsa" entry of PACKAGECONFIG builds for a target whose DISTRO_FEATURES carry
# alsa.
RRECOMMENDS:${PN} += "pipewire-alsa"
