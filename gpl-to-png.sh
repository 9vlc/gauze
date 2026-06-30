#!/bin/sh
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

c_src="$1"
c_out="$2"

if [ -z "$c_src" ]; then
	>&2 echo "--- gpl-to-png.sh ---"
	>&2 echo "Usage: $0 <palette.gpl> [output.png]"
	>&2 echo "Convert GIMP palette files to PNG"
	exit 1
fi

if [ -z "$c_out" ]; then
	c_out="${c_src%gpl}png"
fi

if ! w_im="$(command -v magick)"; then
	if ! w_im="$(command -v convert)"; then
		>&2 echo "Error: ImageMagick not installed!"
		exit 1
	fi
fi

w_colors="$(awk '
	/^[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]+[0-9]+/ {
		printf("xc:rgb(%s,%s,%s)\n", $1, $2, $3)
	}
' "$c_src")"
w_colors="$(echo "$w_colors" | sort -u)"

w_count=$(echo "$w_colors" | wc -l)
if [ $w_count -gt 256 ]; then
	>&2 echo "Error: Palette $c_src has more than 256 colors! ($w_count)"
	exit 1
elif [ $w_count -lt 1 ]; then
	>&2 echo "Error: Palette $c_src doesn't have any colors!"
	exit 1
fi

if [ $w_count -lt 256 ]; then
	for i in $(seq $((256 - w_count))); do
		w_colors="$w_colors xc:rgb(0,0,0)"
	done
fi

if ! "$w_im" $w_colors +append "$c_out"; then
	>&2 echo "ImageMagick exited with a non-zero status!"
	exit 1
fi
echo "$c_src -> $c_out ($w_count entries)"
