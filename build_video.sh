#!/usr/bin/env bash
# Builds a 30s Liaozhai-style anime video from assets/scene*.jpg + assets/narration.mp3
set -euo pipefail
cd "$(dirname "$0")"
FF=$(python3 -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())")
FONT=fonts/NotoSansSC-Regular.woff
FR=25
D=5.5          # per-scene clip length (s)
X=0.5          # crossfade overlap (s)
OFF=5.0        # D - X: start offset between consecutive scenes
F=138          # frames per scene (5.5s * 25fps)
ARGS=()
FILTER=""
for i in 1 2 3 4 5 6; do
  ARGS+=(-loop 1 -t $D -i assets/scene$i.jpg)
  if (( i % 2 == 1 )); then
    Z="min(zoom+0.0009,1.18)"                       # slow zoom in
  else
    Z="if(eq(on,1),1.18,max(zoom-0.0009,1.0))"      # slow zoom out
  fi
  FILTER+="[$((i-1)):v]scale=2752:1536,zoompan=z='$Z':d=$F:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1280x720:fps=$FR,setsar=1,format=yuv420p,"
  FILTER+="drawtext=fontfile=$FONT:textfile=output/subs/s$i.txt:fontcolor=white:fontsize=40:borderw=3:bordercolor=black@0.85:x=(w-text_w)/2:y=h-110:line_spacing=10"
  FILTER+="[v$i];"
done
PREV="v1"
for i in 2 3 4 5 6; do
  OUT="x$i"; [[ $i == 6 ]] && OUT="vout"
  T=$(( (i-1) * 5 ))
  FILTER+="[$PREV][v$i]xfade=transition=fade:duration=$X:offset=$T.0[$OUT];"
  PREV="$OUT"
done
FILTER=${FILTER%;}
"$FF" -y -hide_banner -loglevel error "${ARGS[@]}" -i assets/narration.mp3 \
  -filter_complex "$FILTER" \
  -map "[vout]" -map 6:a \
  -af "apad=whole_dur=30,afade=t=out:st=28.5:d=1.5" \
  -t 30 -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p -r $FR \
  -c:a aac -b:a 128k -movflags +faststart output/liaozhai_30s.mp4
echo "done"
