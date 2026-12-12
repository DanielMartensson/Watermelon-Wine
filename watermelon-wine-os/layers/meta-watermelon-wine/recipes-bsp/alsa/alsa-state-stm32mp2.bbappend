# The ST machine conf only names the HDMI and DMIC PCMs.  alsa-lib's implicit
# "default" device is what SDL and every other ALSA client opens when it is
# not told a device name, and with no pcm.!default in the conf that becomes
# /etc/asound.conf, snd_pcm_open("default") fails with -EHOSTDOWN ("Host is
# down") even though playback_hdmi, plughw:0,0 and hw:0,0 all open and play.
#
# So default has to exist, and it has to go through PipeWire, the seat muxer
# that owns the card.  The old stanza here pointed default straight at
# playback_hdmi, which means two writers on the card: PipeWire holds it, the
# direct hw open races it, and the result is the endless snd_pcm_writei -EIO
# storm / garbled buzz measured with Kodi on 2026-11-24.  PipeWire also does
# the rate conversion this board needs: its I2S -> HDMI link only clocks
# correctly for the 48 kHz family, and any 44.1 kHz-family rate the
# applications ask for arrives about 2.6x too fast on the DMA, pitch-shifted
# and full of underruns.  This layer pins the pipewire graph to 48000, so
# 11-22 kHz mono (Quake), 44100 (OpenAL, Kodi's GUI sounds) and 48000 streams
# all come out clean.  ut99 even states the fact in its own log: "Can't set
# OutputRate of 44100, using system (OS) defaults of 48000".
#
# The generator that copies this file over /etc/asound.conf only does so while
# that file is the one-line OE dummy, so the stanza survives reboots once the
# image ships it here.
#
# The stanzas are written with printf rather than as file:// fragments: bitbake
# resolves a bbappend's file:// entries against the search path of the .bb it
# appends to (the meta-st recipe's own directory), so a fragment kept in this
# layer would never be found, and dropping one in meta-st would put an OS
# change in the wrong layer.  No heredoc either: the shell parser here reads
# the "card STM32MP25DK" style lines of the stanza as unparsed assignments.
do_install:append() {
    printf '%s\n' '' '# Added by meta-watermelon-wine: alsa-lib default PCM through' '# PipeWire, so snd_pcm_open("default") is mixed, not a raw hw race.' '' 'pcm.!default {' '    type pipewire' '}' '' 'ctl.!default {' '    type hw' '    card STM32MP25DK' '}' >> ${D}${sysconfdir}/asound-stm32mp25yx-dk.conf
    printf '%s\n' '' '# Added by meta-watermelon-wine: alsa-lib default PCM (EV1 card).' '' 'pcm.!default {' '    type pipewire' '}' '' 'ctl.!default {' '    type hw' '    card STM32MP25EV1' '}' >> ${D}${sysconfdir}/asound-stm32mp25yx-ev1.conf
}
