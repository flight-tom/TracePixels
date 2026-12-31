#!/bin/bash
# 合併畫面與聲音：H.264（yuv420p、bt709、60 fps）＋AAC，響度 -14 LUFS。用法：encode.sh <畫面.mkv> <輸出.mp4>
set -euo pipefail; cd "$(dirname "$0")"
L="I=-14:TP=-1.5:LRA=11"
M=$(ffmpeg -hide_banner -i build/audio.wav -af "loudnorm=$L:print_format=json" -f null - 2>&1 | sed -n '/^{/,/^}/p')
v() { python3 -c "import json,sys; print(json.loads(sys.argv[1])[sys.argv[2]])" "$M" "$1"; }
ffmpeg -v error -y -i "$1" -i build/audio.wav -map 0:v -map 1:a \
  -af "loudnorm=$L:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset):linear=true,aresample=48000" \
  -c:v libx264 -preset slow -crf 15 -threads 4 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv \
  -c:a aac -b:a 256k -movflags +faststart -shortest "$2"
