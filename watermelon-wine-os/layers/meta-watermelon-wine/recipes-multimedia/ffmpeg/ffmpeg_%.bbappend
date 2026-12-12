# Three OS-level switches for this board, all of them ffmpeg halves Kodi asks
# for and all of them because Kodi is an IPTV player that links the ffmpeg
# this board already has instead of carrying a decoder of its own.
#
# The first is the postprocessing library. Kodi's cmake requires an ffmpeg by
# its library versions and names the postprocessing library among them, and
# ffmpeg builds that library only when its GPL codecs are configured on -
# ffmpeg's own configure says the postproc dependencies are avutil plus gpl.
# This collection's ffmpeg had them off (the seat's own ffmpeg reported
# --disable-gpl), which is why the seat carried the other ffmpeg halves and no
# libpostproc at all.
#
# Kodi is an IPTV player: it links the ffmpeg halves this board already has
# rather than building a decoder of its own onto a root filesystem that has no
# room for one, so the half Kodi's cmake asks for is supplied here, where the
# seat's ffmpeg is defined, and not from inside an app recipe. The GPL codecs
# ffmpeg then carries are what that half and ffmpeg's own postproc filters are
# built from; nothing on the seat's media path needs a licence this switch does
# not already cover.
#
# And ffmpeg's own DRM back end is Kodi's picture side of the same question. Kodi 21.3 carries a hardware video codec and a hardware GLES
# renderer that are both registered off one runtime answer: DVDCodecs/Video/
# DVDVideoCodecDRMPRIME.cpp's Register() asks SupportsDRM(), which walks
# av_hwdevice_iterate_types looking for AV_HWDEVICE_TYPE_DRM, and when that
# walk comes back empty the codec logs "CDVDVideoCodecDRMPRIME: FFMPEG has no
# libdrm support" and returns, so no hardware codec and no drm_prime renderer
# is ever registered and every frame is decoded into system-memory buffers
# that then travel over a memcpy into the GPU upload. On this seat that is the
# difference between a film that keeps its own frame rate and one that does not:
# measured on the pre-switch board, Kodi kept BBB's playhead inside wall time
# (37.468 s of the film in 37.534 s of wall) while presenting 842 of its 1,081
# pictures, all of them dropped on the decoder side and all of them behind that
# one log line, because the seat's two Cortex-A35 cores were doing the decode.
# ffmpeg builds the DRM device type only when its own configure gets
# --enable-libdrm, and upstream's recipe has no libdrm PACKAGECONFIG entry at
# all, so the entry below is this collection's and not a name upstream carries.
# The library is already on the seat as libdrm2 2.4.120-r0.0 (its own half is
# /usr/lib/libdrm.so.2.4.0), the kodi recipe next door already names libdrm in
# DEPENDS, and the switch costs the seat nothing it does not already carry, so
# this is the same place the other two Kodi-asked-for ffmpeg switches live: the
# OS layer, beside the seat's ffmpeg, not inside an app recipe.
#
# The other half is the transport layer an IPTV playlist needs. Kodi hands a
# playlist URL to ffmpeg's own hls demuxer, and that demuxer fetches the
# manifest and the segments through ffmpeg's own protocol handlers, not through
# the curl half Kodi links: an https item answers "https protocol not found,
# recompile FFmpeg with openssl, gnutls or securetransport enabled" and the
# stream dies before Kodi's demuxer is even created, while the very same item
# over plain http reads fine. So every https channel - the overwhelmingly
# common case for an IPTV list - is unreachable until ffmpeg gets a TLS back end.
# This board already carries the openssl halves - the seat resolves libcrypto.so.3
# - so the PACKAGECONFIG entry above only points ffmpeg at what is already
# installed and costs the seat nothing extra.
PACKAGECONFIG:append = " gpl openssl libdrm"

# Upstream's ffmpeg recipe has no libdrm entry, so this collection's is defined
# here: the third word is the dependency the entry pulls, and upstream already
# provides libdrm 2.4.120 in openembedded-core.
PACKAGECONFIG[libdrm] = "--enable-libdrm,--disable-libdrm,libdrm"

# The rebuild changes the contents of the ffmpeg halves this board already
# carries at r0.0, so the deb version has to sort above that one for dpkg -i on
# the seat to replace them rather than refuse. Bumped per release of these
# switches, not per rebuild. r0.2 is the gpl/openssl pair, r0.3 adds the DRM
# back end the hardware video codec and the drm_prime GLES renderer need.
PKGR = "r0.3"
