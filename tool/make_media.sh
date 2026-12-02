#!/usr/bin/env bash
# Regenerates README screenshots, social images and the demo GIF/MP4.
# Requires: flutter, ffmpeg. Run from the repository root.
set -euo pipefail
cd "$(dirname "$0")/.."

(cd example && flutter test test/marketing_images_test.dart --dart-define=MARKETING=true)

frames=marketing/frames
# MP4 for X / LinkedIn uploads (H.264, 30 fps, plays everywhere).
ffmpeg -y -loglevel error -framerate 30 -i "$frames/f_%04d.png" \
  -c:v libx264 -pix_fmt yuv420p -crf 20 -movflags +faststart marketing/demo_1280x720.mp4

# GIF for README / Reddit (smaller, palette-optimised).
ffmpeg -y -loglevel error -framerate 30 -i "$frames/f_%04d.png" \
  -vf "fps=20,scale=800:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
  screenshots/demo.gif

rm -rf "$frames"
ls -lh marketing screenshots/demo.gif
