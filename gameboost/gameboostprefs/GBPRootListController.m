#import <Foundation/Foundation.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <dlfcn.h>

@interface GBPRootListController : PSListController
@end

@implementation GBPRootListController

// ==========================================
// CÁC HÀM GIAO TIẾP VỚI HELPER BÊN DƯỚI HỆ THỐNG
// ==========================================

static int runSystemCommand(const char *command) {
    void *handle = dlopen("/usr/lib/libSystem.B.dylib", RTLD_LAZY);
    int (*sys)(const char *) = dlsym(handle, "system");
    int result = sys ? sys(command) : -1;
    dlclose(handle);
    return result;
}

static int runRootCommand(const char *command) {
    NSString *fullCmd = [NSString stringWithFormat:@"/var/jb/usr/bin/gameboosthelper \"%s\"", command];
    return runSystemCommand(fullCmd.UTF8String);
}

// Hàm đọc dữ liệu dạng văn bản trả về từ Helper (Dùng cho tính năng Phân tích CPU)
static NSString* runRootCommandWithOutput(NSString *command) {
    void *handle = dlopen("/usr/lib/libSystem.B.dylib", RTLD_LAZY);
    FILE * (*sys_popen)(const char *, const char *) = dlsym(handle, "popen");
    int (*sys_pclose)(FILE *) = dlsym(handle, "pclose");
    
    if (!sys_popen || !sys_pclose) {
        dlclose(handle);
        return @"Lỗi: Không thể khởi tạo luồng đọc dữ liệu.";
    }
    
    NSString *fullCmd = [NSString stringWithFormat:@"/var/jb/usr/bin/gameboosthelper \"%@\"", command];
    FILE *fp = sys_popen(fullCmd.UTF8String, "r");
    if (!fp) {
        dlclose(handle);
        return @"Lỗi: Helper không phản hồi.";
    }
    
    NSMutableString *output = [NSMutableString string];
    char buffer[512];
    while (fgets(buffer, sizeof(buffer), fp) != NULL) {
        [output appendFormat:@"%s", buffer];
    }
    sys_pclose(fp);
    dlclose(handle);
    
    return output;
}

// ==========================================
// GIAO DIỆN VÀ NÚT BẤM
// ==========================================

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

// 1. Nút: Dọn dẹp RAM Sâu
- (void)purgeRamAction:(PSSpecifier *)specifier {
    runRootCommand("sync && purge 2>/dev/null");
    
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Hoàn Tất" 
                                                                   message:@"Đã xả Cache và giải phóng RAM mượt mà!" 
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

// 2. Nút: Phân Tích Hệ Thống
- (void)checkSystemStatus:(PSSpecifier *)specifier {
    NSString *report = runRootCommandWithOutput(@"check_status");
    
    // Nếu không quét được dữ liệu thì báo lỗi
    if (report.length < 10) {
        report = @"Lỗi: Không thể lấy dữ liệu. Hãy đảm bảo máy bạn đã cài gói 'adv-cmds' trên Sileo (chứa lệnh ps).";
    }
    
    NSString *finalMessage = [NSString stringWithFormat:@"%@\n\n💡 MẸO ĐỌC LỖI:\n- Nếu 'kernel_task' ăn CPU cao -> Máy bị ép hạ xung do Nhiệt.\n- Nếu 'dasd', 'nsurlsessiond' ăn CPU -> Hệ thống đang tải ngầm.", report];
    
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"🔍 TRẠNG THÁI HIỆN TẠI" 
                                                                   message:finalMessage 
                                                            preferredStyle:UIAlertControllerStyleAlert];
    
    [alert addAction:[UIAlertAction actionWithTitle:@"Đã Rõ" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

// 3. Xử lý khi gạt công tắc
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [super setPreferenceValue:value specifier:specifier];
    
    NSString *key = [specifier propertyForKey:@"key"];
    BOOL isOn = [value boolValue];
    
    // Đánh tiếng cho file Tweak.x biết để làm nội gián nhiệt độ
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFSTR("com.yourname.gameboost.prefs-changed"), NULL, NULL, true);
    
    // Xử lý các lệnh An Toàn
    if ([key isEqualToString:@"daemonEnabled"]) {
        if (isOn) {
            runRootCommand("launchctl unload -w /System/Library/LaunchDaemons/com.apple.crashreportupdater.plist 2>/dev/null");
            runRootCommand("launchctl unload -w /System/Library/LaunchDaemons/com.apple.powerlog.plist 2>/dev/null");
            runRootCommand("launchctl unload -w /System/Library/LaunchDaemons/com.apple.softwareupdateservicesd.plist 2>/dev/null");
        } else {
            runRootCommand("launchctl load -w /System/Library/LaunchDaemons/com.apple.crashreportupdater.plist 2>/dev/null");
            runRootCommand("launchctl load -w /System/Library/LaunchDaemons/com.apple.powerlog.plist 2>/dev/null");
            runRootCommand("launchctl load -w /System/Library/LaunchDaemons/com.apple.softwareupdateservicesd.plist 2>/dev/null");
        }
    }
}

@end
