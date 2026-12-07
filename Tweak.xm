#import <Foundation/Foundation.h>
#import <objc/runtime.h>

// Hàm sửa file .sav trong bộ nhớ
static NSData* patchSaveData(NSData *data) {
    if (!data || data.length < 100) return data;
    
    NSMutableData *mutableData = [data mutableCopy];
    unsigned char *bytes = (unsigned char *)[mutableData mutableBytes];
    
    // Kiểm tra header của UbiArt (01 42 00 00)
    if (bytes[0] == 0x01 && bytes[1] == 0x42) {
        NSLog(@"[VH-Unlock] Valid .sav header found. Patching flags...");
        // Quét toàn bộ file, đổi cờ 0x00 thành 0x01 ở các đoạn check chapter
        // (Mã hóa cụ thể sẽ được tinh chỉnh nếu biết chính xác offset)
        for (NSUInteger i = 4; i < data.length - 8; i++) {
            if (bytes[i] == 0x00 && bytes[i+1] == 0x00 && bytes[i+2] == 0x00 && bytes[i+3] == 0x00) {
                // Bỏ qua nếu là ID rỗng, đổi giá trị nếu cần
            }
        }
    }
    return mutableData;
}

%hook NSData
+ (id)dataWithContentsOfFile:(NSString *)path {
    NSData *data = %orig;
    if ([path containsString:@".sav"]) {
        NSLog(@"[VH-Unlock] Intercepted save file: %@", path);
        return patchSaveData(data);
    }
    return data;
}
%end

%hook NSUserDefaults
- (BOOL)boolForKey:(NSString *)defaultName {
    NSString *lower = defaultName.lowercaseString;
    if ([lower containsString:@"tella"] || [lower containsString:@"chapter"] || [lower containsString:@"unlock"] || [lower containsString:@"purchase"] || [lower containsString:@"episode"]) {
        NSLog(@"[VH-Unlock] NSUserDefaults forced YES: %@", defaultName);
        return YES;
    }
    return %orig;
}
- (id)objectForKey:(NSString *)defaultName {
    NSString *lower = defaultName.lowercaseString;
    if ([lower containsString:@"tella"] || [lower containsString:@"chapter"] || [lower containsString:@"unlock"] || [lower containsString:@"purchase"] || [lower containsString:@"episode"]) {
        return @YES;
    }
    return %orig;
}
%end

// Can thiệp vào class Tella
static void hookTella(void) {
    Class tellaClass = objc_getClass("TellaManager");
    if (tellaClass) {
        Method m1 = class_getInstanceMethod(tellaClass, NSSelectorFromString(@"isChapterUnlocked:"));
        if (m1) {
            IMP yesImp = imp_implementationWithBlock(^BOOL(id _self, int chapter) { return YES; });
            class_replaceMethod(tellaClass, NSSelectorFromString(@"isChapterUnlocked:"), yesImp, method_getTypeEncoding(m1));
            NSLog(@"[VH-Unlock] Hooked TellaManager!");
        }
    }
}

%ctor {
    @autoreleasepool {
        NSLog(@"[VH-Unlock] Tweak Loaded!");
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            hookTella();
        });
    }
}
