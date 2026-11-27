#import <UIKit/UIKit.h>
#import <CallKit/CallKit.h>

// Reports a fake incoming call through CallKit, which iOS presents with the same
// InCallService UI and TUCallCenter plumbing as a real one. Opening
// rtatester://ring?delay=N rings after N seconds, so a test can be started over
// SSH and the phone locked or put down before it rings.
@interface RTAAppDelegate : UIResponder <UIApplicationDelegate, CXProviderDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) CXProvider *provider;
@property (nonatomic, strong) NSUUID *callUUID;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *ringButton;
@property (nonatomic, strong) UISlider *delaySlider;
@property (nonatomic) BOOL answered;
@end

static NSString *const RTADelayKey = @"RingDelay";

@implementation RTAAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    CXProviderConfiguration *configuration = [[CXProviderConfiguration alloc] init];
    configuration.supportsVideo = NO;
    configuration.maximumCallGroups = 1;
    configuration.maximumCallsPerCallGroup = 1;
    configuration.supportedHandleTypes = [NSSet setWithObject:@(CXHandleTypeGeneric)];

    self.provider = [[CXProvider alloc] initWithConfiguration:configuration];
    [self.provider setDelegate:self queue:nil];

    UIViewController *controller = [[UIViewController alloc] init];
    controller.view.backgroundColor = UIColor.systemBackgroundColor;

    self.delaySlider = [[UISlider alloc] init];
    self.delaySlider.minimumValue = 1;
    self.delaySlider.maximumValue = 30;
    self.delaySlider.value = [NSUserDefaults.standardUserDefaults objectForKey:RTADelayKey] ? [NSUserDefaults.standardUserDefaults doubleForKey:RTADelayKey] : 5;
    [self.delaySlider addTarget:self action:@selector(delayChanged) forControlEvents:UIControlEventValueChanged];
    [self.delaySlider.widthAnchor constraintEqualToConstant:UIScreen.mainScreen.bounds.size.width - 80].active = YES;

    self.ringButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.ringButton.titleLabel.font = [UIFont systemFontOfSize:22 weight:UIFontWeightSemibold];
    [self.ringButton addTarget:self action:@selector(ringTapped) forControlEvents:UIControlEventTouchUpInside];
    [self delayChanged];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.textColor = UIColor.secondaryLabelColor;
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.preferredMaxLayoutWidth = UIScreen.mainScreen.bounds.size.width - 40;
    self.statusLabel.text = @"Idle";

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.delaySlider, self.ringButton, self.statusLabel]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [controller.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:controller.view.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:controller.view.centerYAnchor],
    ]];

    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = controller;
    [self.window makeKeyAndVisible];
    [self setStatus:@"Launched"];
    return YES;
}

- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary *)options {
    NSURLComponents *components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    NSTimeInterval delay = 3;
    for (NSURLQueryItem *item in components.queryItems) {
        if ([item.name isEqualToString:@"delay"]) delay = item.value.doubleValue;
    }

    [self ringAfter:delay];
    return YES;
}

- (void)delayChanged {
    self.delaySlider.value = roundf(self.delaySlider.value);
    [NSUserDefaults.standardUserDefaults setDouble:self.delaySlider.value forKey:RTADelayKey];

    int seconds = (int)self.delaySlider.value;
    NSString *title = [NSString stringWithFormat:@"Ring in %d second%@", seconds, seconds == 1 ? @"" : @"s"];
    [UIView performWithoutAnimation:^{
        [self.ringButton setTitle:title forState:UIControlStateNormal];
        [self.ringButton layoutIfNeeded];
    }];
}

- (void)ringTapped {
    [self ringAfter:self.delaySlider.value];
}

// Appends rather than replaces, so a CallKit error is not hidden by the reset
// that tends to follow it.
- (void)setStatus:(NSString *)status {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *existing = self.statusLabel.text ?: @"";
        self.statusLabel.text = [existing stringByAppendingFormat:@"\n%@", status];
    });
    NSLog(@"[RTACallTester] %@", status);

    NSString *line = [NSString stringWithFormat:@"%@ %@\n", NSDate.date, status];
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:@"/var/tmp/rtacalltester.log"];
    if (!handle) {
        [line writeToFile:@"/var/tmp/rtacalltester.log" atomically:NO encoding:NSUTF8StringEncoding error:NULL];
        return;
    }
    [handle seekToEndOfFile];
    [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
    [handle closeFile];
}

- (void)ringAfter:(NSTimeInterval)delay {
    [self setStatus:[NSString stringWithFormat:@"Ringing in %.0f s", delay]];

    // Keeps the app alive if it is backgrounded or the phone is locked while
    // waiting to ring.
    UIApplication *application = UIApplication.sharedApplication;
    __block UIBackgroundTaskIdentifier task = [application beginBackgroundTaskWithExpirationHandler:^{
        [application endBackgroundTask:task];
        task = UIBackgroundTaskInvalid;
    }];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        CXCallUpdate *update = [[CXCallUpdate alloc] init];
        update.remoteHandle = [[CXHandle alloc] initWithType:CXHandleTypeGeneric value:@"RaiseToAnswer Test"];
        update.localizedCallerName = @"RaiseToAnswer Test";
        update.hasVideo = NO;

        self.callUUID = [NSUUID UUID];
        [self.provider reportNewIncomingCallWithUUID:self.callUUID update:update completion:^(NSError *error) {
            [self setStatus:error ? [NSString stringWithFormat:@"Failed: %@", error] : @"Ringing"];
            if (task != UIBackgroundTaskInvalid) [application endBackgroundTask:task];
        }];
    });
}

- (void)providerDidReset:(CXProvider *)provider {
    [self setStatus:@"Reset"];
}

// Stays connected until hung up on the phone, so an answer feels like a real one.
- (void)provider:(CXProvider *)provider performAnswerCallAction:(CXAnswerCallAction *)action {
    [action fulfill];
    self.answered = YES;
    [self setStatus:@"Answered"];
}

- (void)provider:(CXProvider *)provider performEndCallAction:(CXEndCallAction *)action {
    [action fulfill];
    [self setStatus:self.answered ? @"Hung up" : @"Declined"];
    self.answered = NO;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(RTAAppDelegate.class));
    }
}
