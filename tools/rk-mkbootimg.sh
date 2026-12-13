#!/usr/bin/env bash
#
# rk-mkbootimg.sh — make an AOSP mkbootimg output bootable by the Rockchip
# RK3288 `bootrk` loader used on the HL105.
#
# The stock loader does not accept the standard Android boot-image id.  It
# verifies the first 20 bytes of header.id (offset 576) against a SHA1 over:
#
#   kernel  || u32le(kernel_size)
#   ramdisk || u32le(ramdisk_size)
#   second  || u32le(second_size)
#   u32le(tags_addr) || u32le(page_size)
#   u32le(header_version) || u32le(os_version)
#   name[16] || cmdline[512]
#
# Address fields and extra_cmdline are not hashed.  The loader's hardware
# SHA engine also rounds each segment up to a 32-bit word, so every declared
# segment size must be 4-byte aligned.  mkbootimg's zImage and the RSCE
# second stage already are; the gzip ramdisk is usually not.
#
# This wrapper runs the real mkbootimg, then:
#   1. rounds the declared ramdisk size up to the boot page size (mkbootimg
#      has already written the zero padding), and
#   2. writes the Rockchip SHA1 into header.id.
#
# The image is then directly flashable to the 32 MiB `recovery` partition.
#
# Invoked from BoardConfig.mk:
#   BOARD_CUSTOM_MKBOOTIMG = $(DEVICE_PATH)/tools/rk-mkbootimg.sh \
#                            $(HOST_OUT_EXECUTABLES)/mkbootimg
#
set -euo pipefail

die() { echo "rk-mkbootimg: $*" >&2; exit 1; }

[ $# -ge 2 ] || die "usage: rk-mkbootimg.sh <real-mkbootimg> <args...>"
real_mkbootimg=$1
shift
args=("$@")

# Find --output in the original argument list; pass everything to mkbootimg.
out=
want_id=0
prev=
for arg in "${args[@]}"; do
    [ "$prev" = "--output" ] && out=$arg
    [ "$arg" = "--id" ] && want_id=1
    prev=$arg
done
[ -n "$out" ] || die "no --output argument"
[ -x "$real_mkbootimg" ] || die "not executable: $real_mkbootimg"

# The standard mkbootimg id is not what the Rockchip loader checks.  Capture
# its stdout so --id emits only the Rockchip id for build/core's recovery.id.
if [ "$want_id" = 1 ]; then
    "$real_mkbootimg" "${args[@]}" >/dev/null
else
    "$real_mkbootimg" "${args[@]}"
fi
[ -f "$out" ] || die "mkbootimg did not create $out"

u32() { od -An -tu4 -j "$1" -N4 "$out" | tr -d '[:space:]'; }

[ "$(dd if="$out" bs=1 count=8 2>/dev/null)" = "ANDROID!" ] || \
    die "$out is not an Android boot image"

ks=$(u32 8)
rs=$(u32 16)
ss=$(u32 24)
tags=$(u32 32)
page=$(u32 36)
hv=$(u32 40)
osv=$(u32 44)

[ "$page" -ge 4096 ] || die "bad page size $page"
[ $((page % 4)) -eq 0 ] || die "page size $page is not 4-byte aligned"
[ "$hv" -eq 0 ] || die "only Android header_version 0 is supported"
[ $((ks % 4)) -eq 0 ] || die "kernel size $ks is not 4-byte aligned"
[ $((ss % 4)) -eq 0 ] || die "second size $ss is not 4-byte aligned"

align() { echo $(((($1 + $2 - 1) / $2) * $2)); }

new_rs=$(align "$rs" "$page")
kernel_off=$page
ramdisk_off=$((kernel_off + $(align "$ks" "$page")))
second_off=$((ramdisk_off + new_rs))
size=$(wc -c < "$out")
if [ "$ss" -gt 0 ]; then
    [ "$size" -ge $((second_off + ss)) ] || die "truncated second stage"
else
    [ "$size" -ge "$second_off" ] || die "truncated ramdisk"
fi

le32() {
    local v=$1
    printf "\\$(printf '%03o' $((v & 255)))\\$(printf '%03o' $(((v >> 8) & 255)))\\$(printf '%03o' $(((v >> 16) & 255)))\\$(printf '%03o' $(((v >> 24) & 255)))"
}

hexbytes() {
    local hex=$1 i=0
    while [ $i -lt ${#hex} ]; do
        printf "\\$(printf '%03o' 0x${hex:$i:2})"
        i=$((i + 2))
    done
}

# Emit exactly $2 bytes starting at file offset $1.
segment() {
    dd if="$out" bs=4096 skip=$(($1 / 4096)) \
        count=$((($2 + 4095) / 4096)) 2>/dev/null | head -c "$2" || true
}

# Patch the declared ramdisk size first; the id covers the new value.
le32 "$new_rs" | dd of="$out" bs=1 seek=16 conv=notrunc 2>/dev/null

id=$(
    {
        segment "$kernel_off" "$ks"
        le32 "$ks"
        segment "$ramdisk_off" "$new_rs"
        le32 "$new_rs"
        segment "$second_off" "$ss"
        le32 "$ss"
        le32 "$tags"
        le32 "$page"
        le32 "$hv"
        le32 "$osv"
        dd if="$out" bs=1 skip=48 count=16 2>/dev/null
        dd if="$out" bs=1 skip=64 count=512 2>/dev/null
    } | sha1sum | cut -d' ' -f1
)

{ hexbytes "$id"; dd if=/dev/zero bs=1 count=12 2>/dev/null; } | \
    dd of="$out" bs=1 seek=576 conv=notrunc 2>/dev/null

if [ "$want_id" = 1 ]; then
    echo "$id"
fi

echo "rk-mkbootimg: patched $out (ramdisk $rs -> $new_rs, id $id)" >&2
