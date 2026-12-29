// ======================================================================
//  FakeBoot  —  a prank "endless respring" for a jailbroken iPad.
//  When ARMED (a flag file exists), pressing Home shows a black screen
//  with the boot spinner, forever — but SpringBoard stays perfectly
//  healthy underneath, so it never stresses the device and can be turned
//  off instantly over SSH. Off by default. Built by Luigi & Claude.
//
//  Arm:    touch /var/jb/tmp/.a8boot   (then press Home)
//  Disarm: rm /var/jb/tmp/.a8boot      (then respring)
// ======================================================================
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSString *const kFlag = @"/var/jb/tmp/.a8boot";

@interface A8Spin : NSObject
@property (nonatomic, strong) UIView *veil;
@end

@implementation A8Spin
+ (instancetype)shared { static A8Spin *o; static dispatch_once_t t; dispatch_once(&t, ^{ o = [A8Spin new]; }); return o; }

- (void)updateIn:(UIView *)view {
    if (!view) return;
    BOOL armed = [[NSFileManager defaultManager] fileExistsAtPath:kFlag];
    if (!armed) { [self.veil removeFromSuperview]; self.veil = nil; return; }

    if (!self.veil) {
        UIView *v = [[UIView alloc] initWithFrame:view.bounds];
        v.backgroundColor = [UIColor blackColor];
        v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

        UIActivityIndicatorView *spin = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
        spin.color = [UIColor whiteColor];
        spin.translatesAutoresizingMaskIntoConstraints = NO;
        [spin startAnimating];
        [v addSubview:spin];
        [NSLayoutConstraint activateConstraints:@[
            [spin.centerXAnchor constraintEqualToAnchor:v.centerXAnchor],
            [spin.centerYAnchor constraintEqualToAnchor:v.centerYAnchor],
        ]];
        self.veil = v;
    }
    self.veil.frame = view.bounds;
    if (self.veil.superview != view) [view addSubview:self.veil];
    [view bringSubviewToFront:self.veil];
}
@end

static void A8Hook(Class c, SEL s, IMP (^wrap)(IMP old)) {
    Method m = class_getInstanceMethod(c, s); if (!m) return;
    IMP now = wrap(method_getImplementation(m));
    if (!class_addMethod(c, s, now, method_getTypeEncoding(m))) method_setImplementation(m, now);
}

__attribute__((constructor)) static void A8Start(void) {
    @autoreleasepool {
        for (NSString *name in @[@"SBHomeScreenViewController", @"SBRootFolderController"]) {
            Class c = NSClassFromString(name); if (!c || ![c isSubclassOfClass:UIViewController.class]) continue;
            SEL seen = @selector(viewDidAppear:);
            A8Hook(c, seen, ^IMP(IMP old) { return imp_implementationWithBlock(^(UIViewController *me, BOOL anim) {
                ((void (*)(id, SEL, BOOL))old)(me, seen, anim);
                [[A8Spin shared] updateIn:me.view];
            }); });
        }
    }
}
