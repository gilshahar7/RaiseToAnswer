#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <notify.h>
#import "RTASettings.h"

// ChatKit's recognizer behind Messages' "Raise to Listen". The original
// RaiseToAnswer borrowed it for the same reason: it is Apple's own raise-to-ear
// detection, so it already knows the difference between lifting the phone to
// your head and the phone simply being near something.
@interface CKRaiseGesture : NSObject
@property (getter=isEnabled, nonatomic) BOOL enabled;
@property (nonatomic) NSInteger gestureState;
@property (getter=isRecognized, nonatomic, readonly) BOOL recognized;
@property (nonatomic) BOOL proximityState;
- (instancetype)initWithTarget:(id)target action:(SEL)action;
@end

@interface TUCall : NSObject
@end

@interface TUCallCenter : NSObject
+ (instancetype)sharedInstance;
@property (nonatomic, readonly) TUCall *incomingCall;
@property (nonatomic, readonly) NSArray<TUCall *> *currentCalls;
- (void)answerCall:(TUCall *)call;
@end

@interface RTAController : NSObject
@property (nonatomic, strong) CKRaiseGesture *gesture;
@end

@implementation RTAController

+ (instancetype)sharedController {
    static RTAController *controller = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ controller = [[self alloc] init]; });
    return controller;
}

- (instancetype)init {
    if ((self = [super init])) {
        [NSNotificationCenter.defaultCenter addObserver:self
                                               selector:@selector(callStatusChanged:)
                                                   name:@"TUCallCenterCallStatusChangedNotification"
                                                 object:nil];

        // The proximity sensor as seen by SpringBoard, which keeps it on while a
        // call rings even when this app is not frontmost and gets no events.
        int token;
        notify_register_dispatch("com.gilshahar7.raisetoanswer/near", &token, dispatch_get_main_queue(), ^(int t) {
            [self proximityChanged:YES];
        });
        notify_register_dispatch("com.gilshahar7.raisetoanswer/far", &token, dispatch_get_main_queue(), ^(int t) {
            [self proximityChanged:NO];
        });

        // InCallService is often launched by the very call that is ringing, in
        // which case the status change was posted before this observer existed.
        // The call center may also still be catching up on launch, hence the
        // second look.
        dispatch_async(dispatch_get_main_queue(), ^{ [self update]; });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self update];
        });
    }
    return self;
}

- (void)callStatusChanged:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{ [self update]; });
}

- (void)proximityChanged:(BOOL)near {
    if (!self.gesture) return;
    self.gesture.proximityState = near;
    [self raised];
}

// The gesture only runs while a call is ringing, so the motion updates it
// drives are not left on between calls. A call that comes in while another is
// already up is left alone: the phone is at the ear anyway, and you may want to
// tell the first caller something before choosing.
- (void)update {
    TUCallCenter *callCenter = [%c(TUCallCenter) sharedInstance];
    TUCall *incoming = callCenter.incomingCall;
    BOOL waiting = incoming && callCenter.currentCalls.count > 1;
    BOOL armed = incoming && !waiting && RTAEnabled();

    if (armed && !self.gesture) {
        self.gesture = [[%c(CKRaiseGesture) alloc] initWithTarget:self action:@selector(raised)];
        self.gesture.enabled = YES;
    } else if (!armed && self.gesture) {
        self.gesture.enabled = NO;
        self.gesture = nil;
    }
}

// Recognised means a lift toward the head followed by something near the
// sensor, in either order. Proximity alone, like lying face-down or sitting in
// a pocket, is not enough.
- (void)raised {
    TUCall *incoming = [[%c(TUCallCenter) sharedInstance] incomingCall];
    if (!incoming || !self.gesture.recognized) return;

    self.gesture.enabled = NO;
    // SpringBoard plays the connect haptic, but by default only for calls
    // answered this way.
    notify_post("com.gilshahar7.raisetoanswer/answered");
    [[%c(TUCallCenter) sharedInstance] answerCall:incoming];
}

@end

%group RaiseGesture

%hook CKRaiseGesture

// Otherwise the gesture follows the Raise to Listen switch in Settings >
// Messages, which has nothing to do with calls.
+ (BOOL)isRaiseGestureEnabled {
    return YES;
}

// The target is not called reliably on iOS 16, so every state change is checked.
- (void)setGestureState:(NSInteger)state {
    %orig;

    RTAController *controller = [RTAController sharedController];
    if (self == controller.gesture) [controller raised];
}

%end

%end

%ctor {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.InCallService"]) return;

    dlopen("/System/Library/PrivateFrameworks/ChatKit.framework/ChatKit", RTLD_LAZY);
    if (!%c(CKRaiseGesture)) return;

    %init(RaiseGesture);

    dispatch_async(dispatch_get_main_queue(), ^{
        [RTAController sharedController];
    });
}
