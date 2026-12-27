#!/system/bin/sh
MODDIR=${0%/*}

TARGET="/my_product/etc/extension/com.oplus.app-features.xml"
SRC="$MODDIR/com.oplus.app-features.xml"

[ -f "$TARGET" ] || exit 0

# 1. Copy the live system XML to the module folder
cp -f "$TARGET" "$SRC" || exit 1

# 2. Inject the two PLC charge features right before </extend_features>
sed -i 's|</extend_features>|\t<app_feature name="com.oplus.plc_charge.support"/>\n\t<app_feature name="com.oplus.fullscene_plc_charge.support"/>\n</extend_features>|' "$SRC"

# 3. Match original permissions and SELinux context
chmod --reference="$TARGET" "$SRC" 2>/dev/null || chmod 0644 "$SRC"
chcon --reference="$TARGET" "$SRC" 2>/dev/null || chcon u:object_r:system_file:s0 "$SRC"

# 4. Spoof kstat, bind-mount, and hide with SUSFS + KernelSU
ksu_susfs add_sus_kstat "$TARGET" 2>/dev/null
mount -o ro,bind "$SRC" "$TARGET" || continue
ksu_susfs add_sus_mount "$TARGET" 2>/dev/null
ksu_susfs add_try_umount "$TARGET" 1 2>/dev/null
ksud kernel umount add "$TARGET" --flags 2 2>/dev/null
ksu_susfs update_sus_kstat "$TARGET" 2>/dev/null
