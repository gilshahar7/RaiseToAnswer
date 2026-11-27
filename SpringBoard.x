#import <UIKit/UIKit.h>
#import <notify.h>
#import "RTASettings.h"

// The raise gesture in InCallService only recognises once the proximity sensor
// reports something near, but iOS only switches the sensor on for, and only
// delivers its events to, the frontmost app. A call shown as a banner over
// another app sees the lift but never the ear. SpringBoard owns the sensor, so
// it is turned on from here while a call rings and every change is relayed to
// InCallService.
@interface SBProximitySensorManager : NSObject
- (void)client:(id)client wantsProximityDetectionEnabled:(BOOL)enabled;
- (void)addObserver:(id)observer;
- (void)removeObserver:(id)observer;
@end

@interface SpringBoard : UIApplication
- (SBProximitySensorManager *)proximitySensorManager;
@end

typedef NS_ENUM(int, TUCallStatus) {
    TUCallStatusActive = 1,
    TUCallStatusDisconnecting = 5,
    TUCallStatusDisconnected = 6,
};

@interface TUCall : NSObject
@property (nonatomic, readonly) TUCallStatus status;
@property (nonatomic, readonly) NSString *uniqueProxyIdentifier;
@end

@interface TUCallCenter : NSObject
+ (instancetype)sharedInstance;
@property (nonatomic, readonly) TUCall *incomingCall;
@end

@interface RTAProximityRelay : NSObject
@end

@implementation RTAProximityRelay

- (void)proximitySensorManager:(SBProximitySensorManager *)manager objectWithinProximityDidChange:(BOOL)near {
    notify_post(near ? "com.gilshahar7.raisetoanswer/near" : "com.gilshahar7.raisetoanswer/far");
}

@end

static void RTAUpdateProximity(void) {
    static RTAProximityRelay *relay = nil;

    BOOL ringing = [[%c(TUCallCenter) sharedInstance] incomingCall] != nil;
    if (ringing == (relay != nil)) return;

    SBProximitySensorManager *manager = [(SpringBoard *)UIApplication.sharedApplication proximitySensorManager];

    if (ringing) {
        if (!RTAEnabled()) return;
        relay = [RTAProximityRelay new];
        [manager addObserver:relay];
        [manager client:relay wantsProximityDetectionEnabled:YES];
    } else {
        [manager client:relay wantsProximityDetectionEnabled:NO];
        [manager removeObserver:relay];
        relay = nil;
    }
}

// Haptics play from here rather than InCallService because SpringBoard sees
// every call, and is never in the background where UIKit's feedback generators
// stay silent. InCallService only reports which answer was its doing.
static CFAbsoluteTime RTARaisedAnswerTime = 0;

static void RTACallStatusChanged(TUCall *call) {
    static NSMutableSet<NSString *> *connectedCalls = nil;
    if (!connectedCalls) connectedCalls = [NSMutableSet set];

    if (![call isKindOfClass:%c(TUCall)] || !call.uniqueProxyIdentifier) return;
    NSString *callID = call.uniqueProxyIdentifier;

    // Status changes repeat, and a call comes back to active after being held,
    // so each call is tracked to connect and end exactly once.
    if (call.status == TUCallStatusActive && ![connectedCalls containsObject:callID]) {
        [connectedCalls addObject:callID];

        BOOL raised = CFAbsoluteTimeGetCurrent() - RTARaisedAnswerTime < 10;
        RTARaisedAnswerTime = 0;

        if (RTAEnabled() && (raised || RTAConnectHapticOnEveryCall())) {
            RTAPlayHaptic(RTAConnectHaptic(), RTAConnectHapticDuration());
        }
    } else if ((call.status == TUCallStatusDisconnecting || call.status == TUCallStatusDisconnected)
               && [connectedCalls containsObject:callID]) {
        [connectedCalls removeObject:callID];

        if (RTAEnabled()) RTAPlayHaptic(RTADisconnectHaptic(), RTADisconnectHapticDuration());
    }
}

%ctor {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;

    [NSNotificationCenter.defaultCenter addObserverForName:@"TUCallCenterCallStatusChangedNotification"
                                                    object:nil
                                                     queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *notification) {
        RTAUpdateProximity();
        RTACallStatusChanged(notification.object);
    }];

    int token;
    notify_register_dispatch("com.gilshahar7.raisetoanswer/answered", &token, dispatch_get_main_queue(), ^(int t) {
        RTARaisedAnswerTime = CFAbsoluteTimeGetCurrent();
    });
}
