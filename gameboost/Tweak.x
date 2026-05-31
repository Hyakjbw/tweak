#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <notify.h>
#import <substrate.h>

// Đường dẫn lưu file cấu hình do App Cài Đặt (Settings) ghi ra
#define PREF_PATH @"/var/mobile/Library/Preferences/com.yourname.gameboost.plist"

static BOOL thermalEnabled = NO;
static BOOL blurEnabled = NO;
static BOOL forceFpsEnabled = NO;
static BOOL keepAliveEnabled = NO;

// Biến kiểm soát trạng thái của luồng Ép xung
static BOOL isKeepAliveRunning = NO;

// Hàm tải cấu hình
static void loadPrefs() {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:PREF_PATH];
    if (prefs) {
        thermalEnabled = [prefs[@"thermalEnabled"] boolValue];
        blurEnabled = [prefs[@"blurEnabled"] boolValue];
        forceFpsEnabled = [prefs[@"forceFpsEnabled"] boolValue];
        keepAliveEnabled = [prefs[@"keepAliveEnabled"] boolValue];
    }
}

// ==========================================
// 1. NHÓM HOOK CHO GAME VÀ SPRINGBOARD
// ==========================================
%group GameOptimization

// TÍNH NĂNG MỚI: TỰ ĐỘNG KÍCH HOẠT ÉP XUNG KHI VÀO GAME
%hook UIApplication
- (void)applicationDidBecomeActive:(UIApplication *)application {
    %orig; // Vẫn cho app chạy bình thường
    
    // Tránh việc ép xung khi đang ở ngoài màn hình chính (SpringBoard)
    NSString *bundleId = [[NSBundle mainBundle] bundleIdentifier];
    if (![bundleId isEqualToString:@"com.apple.springboard"] && keepAliveEnabled && !isKeepAliveRunning) {
        isKeepAliveRunning = YES;
        
        // Tạo một luồng ẩn (Background Thread) ưu tiên mức cao nhất (HIGH PRIORITY)
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0), ^{
            while (isKeepAliveRunning) {
                // Bắt CPU làm toán liên tục để không bị hạ xung nhịp (Hoạt động giống hệt htop)
                volatile int dummy = 0;
                for(int i = 0; i < 1000; i++) {
                    dummy += i;
                }
                // Ngủ 10 mili-giây rồi lặp lại. Kernel sẽ thấy luồng này luôn bận rộn!
                usleep(10000); 
            }
        });
    }
}

// TỰ ĐỘNG TẮT ÉP XUNG KHI THOÁT GAME (Tránh nóng máy và tốn pin)
- (void)applicationDidEnterBackground:(UIApplication *)application {
    %orig;
    isKeepAliveRunning = NO;
}
%end

// Tắt hiệu ứng Blur (Kính mờ)
%hook MTMaterialView
- (void)setWeighting:(CGFloat)arg1 {
    if (blurEnabled) { %orig(0.0); return; }
    %orig;
}
%end

// Ép màn hình không bao giờ rớt dưới 60Hz
%hook CADisplayLink
- (void)setPreferredFramesPerSecond:(NSInteger)fps {
    if (forceFpsEnabled && fps > 0 && fps < 60) { %orig(60); return; }
    %orig;
}
%end

%hook UIScreen
- (NSInteger)maximumFramesPerSecond {
    if (forceFpsEnabled) return 60;
    return %orig;
}
%end

%end // Kết thúc nhóm GameOptimization


// ==========================================
// 2. NHÓM HOOK "NỘI GIÁN" CHO THERMALMONITORD
// ==========================================
static uint32_t (*orig_notify_post)(const char *name);

static uint32_t hooked_notify_post(const char *name) {
    if (thermalEnabled && name != NULL) {
        // Hủy thư báo nóng, lừa Kernel là máy đang ở 0 độ C
        if (strstr(name, "thermal") != NULL || strstr(name, "Thermal") != NULL) {
            return 0; 
        }
    }
    return orig_notify_post(name);
}


// ==========================================
// 3. BỘ CHỈ HUY (CTOR)
// ==========================================
%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, (CFNotificationCallback)loadPrefs, CFSTR("com.yourname.gameboost.prefs-changed"), NULL, CFNotificationSuspensionBehaviorCoalesce);
    
    NSString *processName = [[NSProcessInfo processInfo] processName];
    
    if ([processName isEqualToString:@"thermalmonitord"]) {
        MSHookFunction((void *)notify_post, (void *)hooked_notify_post, (void **)&orig_notify_post);
    } else {
        %init(GameOptimization);
    }
}
