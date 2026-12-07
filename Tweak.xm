#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static NSArray<NSString *> *VHUnlockSelectors(void) {
    static NSArray *arr;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        arr = @[
            @"hasPurchasedProduct:", @"isProductPurchased:", @"isProductUnlocked:",
            @"hasUnlockedProduct:", @"isUnlocked:", @"isPurchased:",
            @"isChapterUnlocked:", @"isChapterPurchased:", @"isEpisodeUnlocked:",
            @"isEpisodePurchased:", @"hasUnlockedChapter:", @"hasUnlockedEpisode:",
            @"isMultipackPurchased", @"isMultipackUnlocked", @"hasMultipack",
            @"isFullVersionPurchased", @"isFullVersionUnlocked", @"isPremiumUnlocked",
            @"isRestored", @"hasValidReceipt"
        ];
    });
    return arr;
}

static void VHPatchAllClasses(void) {
    NSArray *sels = VHUnlockSelectors();
    int classCount = objc_getClassList(NULL, 0);
    if (classCount <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * classCount);
    objc_getClassList(classes, classCount);

    for (int i = 0; i < classCount; i++) {
        Class cls = classes[i];
        if (!cls) continue;
        const char *name = class_getName(cls);
        if (!name) continue;
        if (strncmp(name, "NS", 2) == 0 || strncmp(name, "UI", 2) == 0 ||
            strncmp(name, "SK", 2) == 0 || strncmp(name, "CA", 2) == 0 ||
            strncmp(name, "__", 2) == 0) continue;

        for (NSString *selName in sels) {
            SEL sel = NSSelectorFromString(selName);
            Method m = class_getInstanceMethod(cls, sel);
            if (!m) continue;
            const char *ret = method_copyReturnType(m);
            BOOL isBool = (strcmp(ret, @encode(BOOL)) == 0 || strcmp(ret, "B") == 0 || strcmp(ret, "c") == 0);
            free((void *)ret);
            if (!isBool) continue;

            IMP yesImp = imp_implementationWithBlock(^BOOL(id _self) { return YES; });
            class_replaceMethod(cls, sel, yesImp, method_getTypeEncoding(m));
            NSLog(@"[vhunlock] + patched -[%@ %@]", NSStringFromClass(cls), selName);
        }
    }
    free(classes);
}

%ctor {
    @autoreleasepool {
        NSLog(@"[vhunlock] loaded");
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            VHPatchAllClasses();
        });
    }
}
