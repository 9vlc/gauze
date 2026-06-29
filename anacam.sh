#!/bin/sh
set -eu

#-
# SPDX-License-Identifier: BSD-3-Clause
# Copyright (c) 2026 Alexey Laurentsyeu <alex@paidbsd.org>
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions
# are met:
#
# 1. Redistributions of source code must retain the above copyright
# 	notice, this list of conditions and the following disclaimer.
# 2. Redistributions in binary form must reproduce the above copyright
# 	notice, this list of conditions and the following disclaimer in the
# 	documentation and/or other materials provided with the distribution.
# 3. Neither the name of the copyright holder nor the names of its
# 	contributors may be used to endorse or promote products derived from
# 	this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
# "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
# LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
# A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
# HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
# SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED
# TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
# PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
# LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
# NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
# SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#-

#
# Main stuff
#

# For Windows
#c_main_driver="dshow"
#c_main_device"video=Logi C270 HD WebCam"

# For Linux
c_main_driver="v4l2"
c_main_device="/dev/video1"

# Video size and squarification
c_main_scale_w="640"
c_main_scale_h="480"

# Path to ffmpeg executable
c_ffmpeg="ffmpeg"
c_ffplay="ffplay"

#
# Analog stage
#

# Video and "Audio" rates
c_astage_vrate="15"
c_astage_arate="48000"

# Intermediate video and "Audio" format
c_astage_vfmt="yuv420p"
c_astage_afmt="s8" # Signed for color overflow magic (bright broken colors!!!)

# Filter
w_astage_cf="volume=volume=0.9,highpass=f=10"

#
# Video stage
#

# Downscale resolution
c_vstage_scaled_w="$((640 / 2))"
c_vstage_scaled_h="$((480 / 2))"

# Palette
c_vstage_palette="/home/alex/Documents/Palettes/FFmpeg/HW-Game-Boy.png"
c_vstage_dither="bayer"

# Filter
# Adjust the contrast
w_vstage_cf=""
# Scale the video down (lanczos)
w_vstage_cf="$w_vstage_cf [0:v]scale=${c_vstage_scaled_w}:${c_vstage_scaled_h}:flags=lanczos[scaled]"
# Apply palette
w_vstage_cf="$w_vstage_cf; [scaled][1:v]paletteuse=dither=$c_vstage_dither[palettized]"
# Scale back up (nearest neighbor)
w_vstage_cf="$w_vstage_cf; [palettized]scale=${c_main_scale_w}:${c_main_scale_h}:flags=neighbor"

#
# FFmpeg functions
#

f_main()
{
	"$c_ffmpeg" -loglevel warning \
		-f "$c_main_driver" -i "$c_main_device" \
		-vf "scale=${c_main_scale_w}:${c_main_scale_h}:flags=lanczos" \
		-pix_fmt yuv420p -f yuv4mpegpipe pipe:
}

f_vstage()
{
	"$c_ffmpeg" -loglevel warning \
		-i - \
		-i "$c_vstage_palette" \
		-lavfi "$w_vstage_cf" \
		-pix_fmt yuv420p -f yuv4mpegpipe pipe:
}

f_astage()
{
	"$c_ffmpeg" -loglevel warning \
		-i pipe: \
		-pix_fmt "$c_astage_vfmt" -f rawvideo -r "$c_astage_vrate" pipe: \
	| "$c_ffmpeg" -loglevel warning \
		-f "$c_astage_afmt" -ar "$c_astage_arate" -i pipe: \
		-lavfi "$w_astage_cf" \
		-f "$c_astage_afmt" -ar "$c_astage_arate" pipe: \
	| "$c_ffmpeg" -loglevel warning \
		-pix_fmt "$c_astage_vfmt" -f rawvideo \
			-s "$c_main_scale_w:$c_main_scale_h" -r "$c_astage_vrate" \
			-i pipe: \
		-pix_fmt yuv420p -f yuv4mpegpipe pipe:
}

# Add the stages as you wish
f_main | f_astage | "$c_ffplay" -loglevel quiet pipe:
