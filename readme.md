# gauze (previously ga-utils)
gauze is a collection of shell scripts for glitch art and fun.

# Photosensitivity warning
This program can produce rapidly flashing lights, bright colors and other visuals that can
trigger photosensitive epilepsy in some people. Please be careful!

# How-To

## vaf.sh
This script can be used to apply audio effects to images and videos interpreted as raw data.

By default, the script saves the output as a libx264 video with a CRF of 0 (lossless).
If you want to save the output as an image, use the `-m` argument to make the script
not specify the output format and CRF, so that FFmpeg automatically determines the output
format.

For more consistent and expected results, use an audio format with the same sample
width as the pixel format (Example: `u8` and `rgb24`). Still, feel free to experiment,
there's a lot of fun glitchy effects you can get from missmatching the widths.

For the general usage, refer to the help message.

For FFmpeg filter documentation, refer [here](https://ffmpeg.org/ffmpeg-filters.html)

## anacam.sh
This is a very DIY script to apply the `video-corruptor.sh` effects and color palettes to live cameras.

Okay honestly I really don't recommend using it unless you're up to tinkering with shell.

No tutorial, sorry.

## gpl-to-png.sh
Convert a GIMP .gpl palette to a PNG color stripe compatible with FFmpeg.
Useful for `anacam.sh`!

You can get palette files at
- [Robert-96/gimp-color-palettes](https://github.com/Robert-96/gimp-color-palettes/tree/main/palettes)
- [denilsonsa/gimp-palettes](https://github.com/denilsonsa/gimp-palettes/tree/master/palettes)
- [GNOME/gimp](https://github.com/GNOME/gimp/tree/master/data/palettes)
