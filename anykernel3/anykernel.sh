### AnyKernel3 Recovery Flasher Script (recoVery)
## Based on osm0sis/AnyKernel3

properties() { '
kernel.string=@RECOVERY_NAME@ (@KERNEL_SHA@) by @MAINTAINER@
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=a12s
device.name2=a12snsxx
device.name3=a12sdd
device.name4=SM-A127F
device.name5=SM-A127M
device.name6=m12
device.name7=m12nsxx
device.name8=m12dd
device.name9=SM-M127F
device.name10=SM-M127G
device.name11=SM-M127N
device.name12=f12
device.name13=SM-F127G
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; }

BLOCK=/dev/block/by-name/recovery;
IS_SLOT_DEVICE=0;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;
MAX_RECOVERY_BYTES=55574528;

. tools/ak3-core.sh;

RECOVERY_IMG="$home/recovery.img";

ui_print " ";
ui_print " - Target    : @BANNER_SUBTITLE@";
ui_print " - Recovery  : @RECOVERY_NAME@";
ui_print " - Kernel    : @KERNEL_INFO@";
ui_print " - Maintainer: @MAINTAINER@";
ui_print " ";

if [ ! -f "$RECOVERY_IMG" ]; then
  abort " ! recovery.img is missing from zip";
fi;

MAGIC="$(dd if="$RECOVERY_IMG" bs=8 count=1 2>/dev/null | tr -cd '[:print:]')";
if [ "$MAGIC" != "ANDROID!" ]; then
  abort " ! recovery.img failed ANDROID! header check (got: $MAGIC)";
fi;

IMG_SIZE="$(wc -c < "$RECOVERY_IMG")";
if [ "$IMG_SIZE" -gt "$MAX_RECOVERY_BYTES" ]; then
  abort " ! recovery.img ($IMG_SIZE bytes) exceeds partition limit ($MAX_RECOVERY_BYTES bytes)";
fi;

if [ ! -e "$BLOCK" ]; then
  abort " ! Recovery block device not found: $BLOCK";
fi;

ui_print " - Flashing recovery.img ($IMG_SIZE bytes) to $BLOCK...";
dd if="$RECOVERY_IMG" of="$BLOCK" bs=4096 || abort " ! Failed to write recovery partition";
sync;

ui_print " ";
ui_print " - @RECOVERY_NAME@ flashed cleanly.";
ui_print " - Reboot to recovery to verify.";
ui_print " ";
