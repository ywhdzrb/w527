#!/system/bin/sh
# stdout/stderr are already redirected by the parent C process.
set -x

echo "========================================="
echo "[$(date)] magisk-poc.sh started"
echo "========================================="

HOMEDIR=$1
APK_PATH=$2

echo "[INFO] HOMEDIR=$HOMEDIR"
echo "[INFO] APK_PATH=$APK_PATH"
echo "[INFO] Current UID: $(id)"

if [ $(id -u) != 0 ]; then
    echo "[FATAL] Root user only, current uid=$(id -u)"
    exit 1
fi

echo "[INFO] Entering HOMEDIR..."
cd $HOMEDIR || { echo "[FATAL] Cannot cd to $HOMEDIR"; exit 1; }
echo "[INFO] PWD=$(pwd)"
echo "[INFO] Files in HOMEDIR:"
ls -la

ln -fs magiskinit magiskpolicy
ln -fs magiskinit magisk
echo "[INFO] Symlinks created"

echo "[INFO] Running magiskpolicy..."
./magiskpolicy --live --magisk "allow magisk * * *"
echo "[INFO] magiskpolicy exit code: $?"

echo "[INFO] Remount / rw..."
mount -o rw,remount / 2>&1
mount | grep " / "

echo "[INFO] Installing magisk binaries into /sbin..."
mkdir -p /sbin
rm -f /sbin/.init-stamp
cp magiskinit /sbin/magiskinit
chmod 755 /sbin/magiskinit
ln -sf magiskinit /sbin/magisk
ln -sf magiskinit /sbin/magiskpolicy
touch /sbin/.init-stamp
ls -la /sbin/ | head -20

export PATH=/sbin:$PATH
echo "[INFO] PATH=$PATH"

echo "[INFO] magisk -c: $(magisk -c 2>&1)"

echo "[INFO] Starting magisk --post-fs-data..."
setsid magisk --post-fs-data
echo "[INFO] magisk --post-fs-data exit: $?"
sleep 2

# Android 的 force-stop 会按 /acct/uid_<appuid>/pid_<pid> 整组杀进程；
# magiskd 从 app 进程 fork 出来会继承该 cgroup，必须移到根 cgroup 才能扛住清理键
echo "[INFO] Moving magiskd out of app cgroup..."
for p in $(pidof magiskd); do
    echo $p > /acct/cgroup.procs 2>/dev/null && echo "[INFO] moved magiskd $p"
done
cat /proc/$(pidof magiskd | awk '{print $1}')/cgroup 2>/dev/null
echo "[INFO] Starting magisk --service..."
setsid magisk --service
echo "[INFO] magisk --service exit: $?"
sleep 1
echo "[INFO] Starting magisk --boot-complete..."
setsid magisk --boot-complete
echo "[INFO] magisk --boot-complete exit: $?"

echo "[INFO] su test: $(su -c id 2>&1 | head -1)"

if pm list packages 2>/dev/null | grep -q "com.topjohnwu.magisk"; then
    echo "[INFO] Magisk Manager 已安装，跳过"
else
    if [ -f "$APK_PATH" ]; then
        echo "[INFO] Installing Magisk Manager APK..."
        pm install -r "$APK_PATH"
        echo "[INFO] pm install exit: $?"
    else
        echo "[WARN] APK not found at $APK_PATH"
    fi
fi

echo "[$(date)] Magisk loaded successfully via POC!"
echo "========================================="
