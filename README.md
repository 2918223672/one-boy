# One Boy

`oneboy.m` is a self-contained MATLAB music visualizer for “孤独的自由”. The song, timed lyrics, background image, story video, story audio, and outro still are embedded in the MATLAB file, so no companion media files are needed.

## Run

Open `oneboy.m` in MATLAB and run it. The visualizer plays the song at 1× speed, shows the story animation once, then holds on its still image while the song and synchronized lyrics continue. The story's spoken passages are played from the embedded video audio. After the song ends, the final spoken line from the video plays with its lyric display.

The script creates temporary media files at runtime so MATLAB can decode the embedded audio and video, then removes them when the visualizer closes.

## Requirements

- MATLAB with audio and video playback support
- Image Processing Toolbox for image resizing and smoothing functions

