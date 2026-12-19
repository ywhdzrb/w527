#!/system/bin/sh
echo "<0>W527VDC args:$*" > /dev/kmsg
case " $* " in
  *" cryptfs enablefilecrypto "*|*" cryptfs init_user0 "*)
    /vendor/etc/vdc-real "$@"
    rc=$?
    echo "<0>W527VDC rc=$rc args:$*" > /dev/kmsg
    if [ $rc -ne 0 ]; then
      logcat -d -b all -t 80 2>/dev/null | grep -iE "vold|fscrypt|keymaster|keystore2|TrustyKeymaster|fs_mgr" | tail -18 | while IFS= read -r l; do
        echo "<0>W527VLOG $l" > /dev/kmsg
      done
    fi
    exit $rc
    ;;
  *)
    exit 0
    ;;
esac
