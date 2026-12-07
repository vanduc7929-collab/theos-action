#import <Foundation/Foundation.h>
#import <StoreKit/StoreKit.h>
#import <objc/runtime.h>

// 1. Đánh chặn toàn diện NSUserDefaults cho các key của Tella và Store
%hook NSUserDefaults
- (BOOL)boolForKey:(NSString *)defaultName {
    NSString *lower = defaultName.lowercaseString;
    if ([lower containsString:@"tella"] || [lower containsString:@"store"] || [lower containsString:@"unlock"] || [lower containsString:@"purchase"] || [lower containsString:@"chapter"] || [lower containsString:@"episode"]) {
        NSLog(@"[vhunlock] NSUserDefaults boolForKey YES: %@", defaultName);
        return YES;
    }
    return %orig;
}
- (id)objectForKey:(NSString *)defaultName {
    NSString *lower = defaultName.lowercaseString;
    if ([lower containsString:@"tella"] || [lower containsString:@"store"] || [lower containsString:@"unlock"] || [lower containsString:@"purchase"] || [lower containsString:@"chapter"] || [lower containsString:@"episode"]) {
        NSLog(@"[vhunlock] NSUserDefaults objectForKey YES: %@", defaultName);
        return @YES;
    }
    return %orig;
}
%end

// 2. Quét toàn bộ class (bao gồm cả class C++ bọc ObjC) để tìm hàm unlock
static void VHPatchAllClasses(void) {
    int classCount = objc_getClassList(NULL, 0);
    if (classCount <= 0) return;
    Class *classes = (Class *)malloc(sizeof(Class) * classCount);
    objc_getClassList(classes, classCount);

    for (int i = 0; i < classCount; i++) {
        Class cls = classes[i];
        const char *name = class_getName(cls);
        if (!name) continue;
        
        // Bỏ qua class hệ thống nhưng GIỮ LẠI các class có chữ Tella
        NSString *className = [NSString stringWithUTF8String:name];
        if (([className hasPrefix:@"NS"] || [className hasPrefix:@"UI"] || [className hasPrefix:@"SK"]) && ![className containsString:@"Tella"]) continue;

        unsigned int methodCount = 0;
        Method *methods = class_copyMethodList(cls, &methodCount);
        for (unsigned int j = 0; j < methodCount; j++) {
            NSString *selName = NSStringFromSelector(method_getName(methods[j]));
            NSString *lower = selName.lowercaseString;
            
            // Tìm các hàm liên quan đến mở khóa, Tella, Store
            if ([lower containsString:@"unlock"] || [lower containsString:@"purchase"] || 
                [lower containsString:@"episode"] || [lower containsString:@"chapter"] || 
                [lower containsString:@"tella"] || [lower containsString:@"store"] || [lower containsString:@"owned"]) {
                
                const char *ret = method_copyReturnType(methods[j]);
                BOOL isBool = (strcmp(ret, @encode(BOOL)) == 0 || strcmp(ret, "B") == 0 || strcmp(ret, "c") == 0);
                BOOL isInt = (strcmp(ret, @encode(int)) == 0 || strcmp(ret, @encode(NSInteger)) == 0 || strcmp(ret, "i") == 0 || strcmp(ret, "q") == 0);
                free((void *)ret);

                if (isBool) {
                    IMP yesImp = imp_implementationWithBlock(^BOOL(id _self) {
                        NSLog(@"[vhunlock] Hooked BOOL -[%@ %@] -> YES", className, selName);
                        return YES;
                    });
                    class_replaceMethod(cls, method_getName(methods[j]), yesImp, method_getTypeEncoding(methods[j]));
                } else if (isInt) {
                    IMP intImp = imp_implementationWithBlock(^NSInteger(id _self) {
                        NSLog(@"[vhunlock] Hooked INT -[%@ %@] -> 1", className, selName);
                        return 1;
                    });
                    class_replaceMethod(cls, method_getName(methods[j]), intImp, method_getTypeEncoding(methods[j]));
                }
            }
        }
        free(methods);
    }
    free(classes);
}

%ctor {
    @autoreleasepool {
        NSLog(@"[vhunlock] v3 loaded");
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            VHPatchAllClasses();
        });
    }
}
