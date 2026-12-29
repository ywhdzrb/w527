import android.os.IBinder;
import android.os.SystemClock;
import java.lang.reflect.Method;

public class PowerCtl {
    static Object getPower() throws Exception {
        Class<?> sm = Class.forName("android.os.ServiceManager");
        Method getService = sm.getMethod("getService", String.class);
        IBinder binder = (IBinder) getService.invoke(null, "power");
        Class<?> stub = Class.forName("android.os.IPowerManager$Stub");
        Method asInterface = stub.getMethod("asInterface", IBinder.class);
        return asInterface.invoke(null, binder);
    }

    static void writeFile(String path, String val) {
        try {
            java.io.FileOutputStream fos = new java.io.FileOutputStream(path);
            fos.write(val.getBytes());
            fos.close();
        } catch (Throwable t) {
        }
    }

    static void wake() throws Exception {
        // 先恢复 CPU 上限，避免灭屏降频守护轮询窗口内唤醒变慢
        for (int p = 0; p < 4; p++) {
            writeFile("/sys/devices/system/cpu/cpufreq/policy" + p + "/scaling_max_freq", "1820000\n");
        }
        Object pm = getPower();
        Method m = pm.getClass().getMethod("wakeUp", long.class, String.class, String.class);
        m.invoke(pm, SystemClock.uptimeMillis(), "F9", "android");
    }

    static void sleep() throws Exception {
        Object pm = getPower();
        Method m = pm.getClass().getMethod("goToSleep", long.class, int.class, int.class);
        m.invoke(pm, SystemClock.uptimeMillis(), 0, 0);
    }

    public static void main(String[] args) throws Exception {
        String cmd = args.length > 0 ? args[0] : "wake";
        if ("wake".equals(cmd)) {
            wake();
        } else if ("sleep".equals(cmd)) {
            sleep();
        } else if ("daemon".equals(cmd)) {
            // 与 f9sleep.sh 通过 FIFO 通信：'w'=唤醒，'s'=熄屏
            String fifo = args.length > 1 ? args[1] : "/data/adb/f9power.fifo";
            java.io.File f = new java.io.File(fifo);
            while (true) {
                try {
                    // 修复：路径若被误建成普通文件（shell 重定向竞态）就删掉重建 FIFO
                    if (f.exists() && !f.isFile()) {
                        // 已是 FIFO，直接用
                    } else {
                        f.delete();
                        new ProcessBuilder("/system/bin/mkfifo", fifo).inheritIO().start().waitFor();
                    }
                    java.io.BufferedReader r = new java.io.BufferedReader(new java.io.FileReader(f));
                    String line;
                    while ((line = r.readLine()) != null) {
                        try {
                            if (line.startsWith("w")) wake();
                            else if (line.startsWith("s")) sleep();
                        } catch (Throwable t) {
                            System.err.println("powerctl: " + t);
                        }
                    }
                    r.close();
                } catch (Throwable t) {
                    System.err.println("powerctl: fifo error: " + t);
                }
                Thread.sleep(100);
            }
        }
    }
}
