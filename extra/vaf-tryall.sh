#!/bin/sh
# Script to try every combo of pixel formats and audio sample depths.
# Slow. Generates a LOT of images.

set -u

c_jobs=$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 8)

w_aud_fmts="
	u8 s8
	alaw
	u16le u16be s16le s16be
	u32le u32be s32le s32be
"

#u24le u24be s24le s24be
w_pix_fmts="$(ffmpeg -loglevel warning -pix_fmts | awk '/^IO/{print $2}')"

if [ "$#" -lt 1 ] || [ ! -x ./vaf.sh ]; then
	cat >&2 << eol
Usage: ./extra/tryall.sh [out dir] [vaf.sh args]
vaf.sh must be in the working directory
Do not provide -m, -p, -a and -o to vaf.sh
eol
	exit 1
fi

a_out_dir=$1
shift
mkdir -p -- "$a_out_dir" || exit 1

# does vaf even work with the provided args??
if ! ./vaf.sh -m -o "$a_out_dir/check.png" "$@"; then
	rm -f -- "$a_out_dir/check.png"
	exit 1
fi

w_pids=
w_running=0

wait_batch()
{
	for w_pid in $w_pids; do
		wait "$w_pid"
	done
	w_pids=
	w_running=0
}

for f_afmt in $w_aud_fmts; do
	for f_pfmt in $w_pix_fmts; do
		w_out_file="$a_out_dir/$f_afmt.$f_pfmt.png"
		./vaf.sh -m -a "$f_afmt" -p "$f_pfmt" -o "$w_out_file" "$@" &

		w_pids="$w_pids $!"
		w_running=$((w_running + 1))

		if [ "$w_running" -eq "$c_jobs" ]; then
			wait_batch
		fi
	done
done

wait_batch
