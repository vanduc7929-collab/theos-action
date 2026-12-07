#import <Foundation/Foundation.h>
#import <StoreKit/StoreKit.h>
#import <objc/runtime.h>

// 1. Tự động bật mọi cờ mở khóa trong NSUserDefaults
%hook NSUserDefaults
- (BOOL)boolForKey:(NSString *)defaultName {
    if ([defaultName.lowercaseString containsString:@"unlock"] ||
        [defaultName.lowercaseString containsString:@"purchase"] ||
        [defaultName.lowercaseString containsString:@"chapter"] ||
        [defaultName.lowercaseString containsString:@"episode"] ||
        [defaultName.lowercaseString containsString:@"multipack"] ||
        [defaultName.lowercaseString containsString:@"store"]) {
        NSLog(@"[vhunlock] Forced NSUserDefaults YES for key: %@", defaultName);
        return YES;
    }
    return %orig;
}
%end

// 2. Chặn màn hình bắt mua hàng (nếu có hiện ra)
%hook SKStoreProductViewController
- (void)loadProductWithParameters:(NSDictionary *)parameters completionBlock:(void (^)(BOOL, NSError *))block {
    NSLog(@"[vhunlock] Intercepted SKStoreProductViewController");
    if (block) block(YES, nil);
}
%end

// 3. Quét toàn bộ class của game xem có hàm nào chứa chữ "Unlock" hay "Purchase" không
static void VHPatchAllClasses(void) {
    int classCount = objc_getClassList(NULL, 0);
    if (classCount <= 0) return;
    Class *classes = (Class *)malloc(sizeof(Class) * classCount);
    objc_getClassList(classes, classCount);

    for (int i = 0; i < classCount; i++) {
        Class cls = classes[i];
        const char *name = class_getName(cls);
        if (!name) continue;
        
        // Chỉ quét các class của game, bỏ qua class hệ thống
        if (strncmp(name, "NS", 2) == 0 || strncmp(name, "UI", 2) == 0 || strncmp(name, "SK", 2) == 0) continue;

        unsigned int methodCount = 0;
        Method *methods = class_copyMethodList(cls, &methodCount);
        for (unsigned int j = 0; j < methodCount; j++) {
            NSString *selName = NSStringFromSelector(method_getName(methods[j]));
            NSString *lower = selName.lowercaseString;
            
            if ([lower containsString:@"unlock"] || [lower containsString:@"purchase"] || [lower containsString:@"episode"] || [lower containsString:@"chapter"]) {
                const char *ret = method_copyReturnType(methods[j]);
                if (strcmp(ret, @encode(BOOL)) == 0 || strcmp(ret, "B") == 0 || strcmp(ret, "c") == 0) {
                    free((void *)ret);
                    IMP yesImp = imp_implementationWithBlock(^BOOL(id _self) {
                        NSLog(@"[vhunlock] Hooked -[%@ %@] -> YES", NSStringFromClass([_self class]), selName);
                        return YES;
                    });
                    class_replaceMethod(cls, method_getName(methods[j]), yesImp, method_getTypeEncoding(methods[j]));
                } else {
                    free((void *)ret);
                }
            }
        }
        free(methods);
    }
    free(classes);
}

%ctor {
    @autoreleasepool {
        NSLog(@"[vhunlock] v2 loaded");
        // Chờ 2 giây để game load xong save data
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            VHPatchAllClasses();
        });
    }
}
