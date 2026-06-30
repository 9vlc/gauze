#!/bin/sh
#-
# SPDX-License-Identifier: BSD-3-Clause
# Copyright (c) 2023-2026 Alexey Laurentsyeu <alex@paidbsd.org>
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
# vaf.sh - Why not apply audio effects to video data?
# Previously video-corruptor.sh
# PreviouslyPreviously image-corruptor.sh
#
set -u

#
# Defaults
#
c_aud_fmt="u8"
c_aud_rate="44100"
c_pix_fmt="yuv420p"
c_vid_codec="libx264"
c_vid_crf="0" # Do lossless for crispy pixels

#
# Some functions
#
error()
{
	>&2 printf 'Error: %s\n' "$@"
	exit 1
}

helpmsg()
{
	>&2 cat << eol
--- vaf.sh ---
Usage: $0 -i [input] -o [output] ... -f [ffmpeg args]

Arguments:
  -i 		Input video file
  -o 		Output video file
  -f		Start of FFmpeg arguments
  -p 		Intermediate raw video pixel format
  -r 		Intermediate raw audio rate
  -a 		Intermediate raw audio format
  -c 		Output file CRF
  -m		Let FFmpeg automatically detect output format
  -h 		Show this message

Example usage:
$ ./vaf.sh -i image.png -m -o corrupt.png \\
	-f -af afftfilt="real=re*cos(1)-im*sin(1):imag=re*sin(1)+im*cos(1)"

$ ./vaf.sh -i video.mp4 -o corrupt.mp4 -a s8 \\
	-f -af highpass=f=10
eol
	exit 1
}

if [ -z "$*" ]; then
	helpmsg
fi

#
# Parse arguments
#

a_m_set=0
a_f_set=0
a_num=1
for a in "$@"; do
	a_num=$((a_num+1))
	case "$a" in
	-i) eval a_input="\$$a_num" ;;
	-o) eval a_output="\$$a_num" ;;
	-p) eval c_pix_fmt="\$$a_num" ;;
	-r) eval c_aud_rate="\$$a_num" ;;
	-a) eval c_aud_fmt="\$$a_num" ;;
	-c) eval c_vid_crf="\$$a_num" ;;
	-m) a_m_set=1 ;;
	-f) shift $((a_num-1)) ; a_f_set=1; break ;;
	-h) helpmsg ;;
	*) : ;;
	esac
done

#
# Run some checks
#

if ! command -v ffmpeg >/dev/null || ! command -v ffprobe >/dev/null; then
	error "FFmpeg / FFprobe not found"
elif [ -z "${a_input:-}" ]; then
	error "Missing input file"
elif [ -z "${a_output:-}" ]; then
	error "Missing output file"
elif ! ( touch "$a_output" && rm "$a_output" ) >/dev/null 2>&1; then
	error "Cannot write to $output_file"
elif [ "$a_f_set" -eq 0 ] || [ -z "${*:-}" ]; then
	error \
		"No FFmpeg filter pipeline after '-f', please add one" \
		"Example: -f -af highpass=f=50" \
		"https://ffmpeg.org/ffmpeg-filters.html"
fi

#
# Grab dimensions and framerate
#
eval "$(ffprobe -loglevel error \
	-select_streams v:0 \
	-show_entries stream=width,height,avg_frame_rate \
	-of default=noprint_wrappers=1 \
	"$a_input")"

w_width="$width" ; unset width
w_height="$height" ; unset height
w_avg_frame_rate="$avg_frame_rate" ; unset avg_frame_rate

ffmpeg -loglevel warning -y \
	-i "$a_input" \
	-c:v rawvideo \
	-pix_fmt "$c_pix_fmt" \
	-f rawvideo \
	pipe: \
| ffmpeg -loglevel warning -y \
	-f "$c_aud_fmt" \
	-ar "$c_aud_rate" \
	-i pipe: \
	"$@" `: corruption args` \
	-f "$c_aud_fmt" \
	pipe: \
| if [ "$a_m_set" -eq 0 ]; then
	ffmpeg -loglevel warning -y \
		-f rawvideo \
		-r "$w_avg_frame_rate" \
		-video_size "${w_width}x${w_height}" \
		-pix_fmt "$c_pix_fmt" \
		-i pipe: \
		-c:v "$c_vid_codec" \
		-crf "$c_vid_crf" \
		"$a_output" || exit "$?"
  else
	ffmpeg -loglevel warning -y \
		-f rawvideo \
		-r "$w_avg_frame_rate" \
		-video_size "${w_width}x${w_height}" \
		-pix_fmt "$c_pix_fmt" \
		-i pipe: \
		"$a_output" || exit "$?"
  fi
