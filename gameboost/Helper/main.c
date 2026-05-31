#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <dlfcn.h>

int main(int argc, char *argv[]) {
    // Ép quyền Root
    setuid(0);
    setgid(0);
    
    // Bơm bản đồ đường dẫn của RootHide để Helper tìm thấy lệnh ps, awk, head...
    setenv("PATH", "/var/jb/usr/local/sbin:/var/jb/usr/local/bin:/var/jb/usr/sbin:/var/jb/usr/bin:/var/jb/sbin:/var/jb/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin", 1);
    
    if (argc > 1) {
        void *handle = dlopen("/usr/lib/libSystem.B.dylib", RTLD_LAZY);
        if (handle) {
            int (*sys)(const char *) = dlsym(handle, "system");
            if (sys) {
                // NẾU NHẬN LỆNH KIỂM TRA TRẠNG THÁI
                if (strcmp(argv[1], "check_status") == 0) {
                    printf("🔥 TOP 5 TIẾN TRÌNH ĂN CPU:\n");
                    sys("ps -axo pcpu,pmem,comm -r | head -n 6 | tail -n 5 | awk '{print \"CPU: \"$1\"% | RAM: \"$2\"% | \"$3}'");
                    
                    printf("\n🧠 TOP 5 TIẾN TRÌNH ĂN RAM:\n");
                    sys("ps -axo pmem,pcpu,comm -m | head -n 6 | tail -n 5 | awk '{print \"RAM: \"$1\"% | CPU: \"$2\"% | \"$3}'");
                    
                    dlclose(handle);
                    return 0;
                }
                
                // CÁC LỆNH BÌNH THƯỜNG KHÁC (killall, launchctl...)
                int result = sys(argv[1]);
                dlclose(handle);
                return result;
            }
            dlclose(handle);
        }
    }
    return 0;
}
