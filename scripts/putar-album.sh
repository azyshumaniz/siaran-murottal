#!/usr/bin/env bash
# Mengunduh rekaman album pilihan dari rilis repo ini, lalu memutarnya
# berulang ke siaran langsung sampai batas menit tercapai.
set -euo pipefail

ALBUM="${ALBUM:?nomor album belum diisi}"
MENIT="${MENIT:-120}"
BASIS_URL="${BASIS_URL:?alamat dasar rilis belum diisi}"
KUNCI_STREAM="${KUNCI_STREAM:-}"

BERKAS="rekaman-${ALBUM}.mp4"
echo "unduh $BERKAS"
curl -L --fail --retry 3 --connect-timeout 30 --max-time 1800 \
  -o "$BERKAS" "$BASIS_URL/$BERKAS"
[ -s "$BERKAS" ] || { echo "unduhan kosong: $BERKAS" >&2; exit 1; }

durasi="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$BERKAS")"
echo "rekaman siap: $BERKAS, durasi ${durasi} detik"

[ -n "$KUNCI_STREAM" ] || { echo "kunci stream kosong" >&2; exit 1; }
TUJUAN="rtmps://a.rtmps.youtube.com:443/live2/${KUNCI_STREAM}"

echo "mulai siaran album $ALBUM selama $MENIT menit"
set +e
timeout "$((MENIT * 60))" ffmpeg -hide_banner -loglevel warning \
  -re -stream_loop -1 -i "$BERKAS" \
  -c:v libx264 -preset ultrafast -b:v 2000k -maxrate 2000k -bufsize 4000k \
  -pix_fmt yuv420p -g 60 -keyint_min 60 -sc_threshold 0 -r 30 \
  -c:a aac -b:a 128k -ar 44100 \
  -f flv "$TUJUAN"
kode=$?
set -e

echo "ffmpeg berhenti, kode $kode"
if [ "$kode" -ne 0 ] && [ "$kode" -ne 124 ]; then
  exit "$kode"
fi
