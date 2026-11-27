#import "../RTASettings.h"
#import <Preferences/PSListController.h>
#import <Preferences/PSListItemsController.h>
#import <Preferences/PSSpecifier.h>

@interface PSSpecifier (Private)
- (void)setValues:(NSArray *)values titles:(NSArray *)titles;
- (void)setButtonAction:(SEL)action;
@end

typedef NS_ENUM(NSInteger, RTAHapticEvent) {
    RTAHapticEventConnect,
    RTAHapticEventDisconnect,
};

static NSString *const RTAHapticEventProperty = @"RTAHapticEvent";

static RTAHaptic RTAHapticForEvent(RTAHapticEvent event) {
    return event == RTAHapticEventConnect ? RTAConnectHaptic() : RTADisconnectHaptic();
}

static double RTADurationForEvent(RTAHapticEvent event) {
    return event == RTAHapticEventConnect ? RTAConnectHapticDuration() : RTADisconnectHapticDuration();
}

@interface RTARootListController : PSListController
@end

@implementation RTARootListController

- (NSArray *)specifiers {
    if (_specifiers) return _specifiers;

    NSMutableArray *specifiers = [NSMutableArray array];

    PSSpecifier *general = [PSSpecifier emptyGroupSpecifier];
    [general setProperty:@"Raise the phone to your ear while it rings to answer."
                  forKey:@"footerText"];
    [specifiers addObject:general];

    [specifiers addObject:[PSSpecifier preferenceSpecifierNamed:@"Enabled"
                                                         target:self
                                                            set:@selector(setEnabledValue:specifier:)
                                                            get:@selector(readEnabledValue:)
                                                         detail:nil
                                                           cell:PSSwitchCell
                                                           edit:nil]];

    PSSpecifier *connect = [PSSpecifier groupSpecifierWithName:@"Call Connected"];
    [connect setProperty:@"With \"Every Call\" off, the haptic only plays for calls answered by the raising gesture."
                  forKey:@"footerText"];
    [specifiers addObject:connect];
    [specifiers addObjectsFromArray:[self hapticSpecifiersForEvent:RTAHapticEventConnect]];
    [specifiers addObject:[PSSpecifier preferenceSpecifierNamed:@"Every Call"
                                                         target:self
                                                            set:@selector(setEveryCallValue:specifier:)
                                                            get:@selector(readEveryCallValue:)
                                                         detail:nil
                                                           cell:PSSwitchCell
                                                           edit:nil]];

    PSSpecifier *disconnect = [PSSpecifier groupSpecifierWithName:@"Call Ended"];
    [disconnect setProperty:@"Plays when a call ends."
                     forKey:@"footerText"];
    [specifiers addObject:disconnect];
    [specifiers addObjectsFromArray:[self hapticSpecifiersForEvent:RTAHapticEventDisconnect]];

    PSSpecifier *about = [PSSpecifier groupSpecifierWithName:@"About"];
    [about setProperty:@"Made by gilshahar7" forKey:@"footerText"];
    [specifiers addObject:about];
    [specifiers addObject:[self linkNamed:@"Reddit (u/gilshahar7)" icon:@"Reddit" action:@selector(openReddit)]];
    [specifiers addObject:[self linkNamed:@"Source Code" icon:@"GitHub" action:@selector(openSource)]];
    [specifiers addObject:[self linkNamed:@"Donate" icon:@"Donate" action:@selector(openDonate)]];

    _specifiers = specifiers;
    return _specifiers;
}

- (PSSpecifier *)linkNamed:(NSString *)name icon:(NSString *)icon action:(SEL)action {
    PSSpecifier *link = [PSSpecifier preferenceSpecifierNamed:name
                                                       target:self
                                                          set:nil
                                                          get:nil
                                                       detail:nil
                                                         cell:PSButtonCell
                                                         edit:nil];
    [link setButtonAction:action];
    [link setProperty:[UIImage imageNamed:icon inBundle:[NSBundle bundleForClass:self.class] compatibleWithTraitCollection:nil]
               forKey:@"iconImage"];
    return link;
}

- (void)openURLString:(NSString *)string {
    [UIApplication.sharedApplication openURL:[NSURL URLWithString:string] options:@{} completionHandler:nil];
}

- (void)openReddit {
    [self openURLString:@"https://www.reddit.com/user/gilshahar7/"];
}

- (void)openSource {
    [self openURLString:@"https://github.com/gilshahar7/RaiseToAnswer"];
}

- (void)openDonate {
    [self openURLString:@"https://www.paypal.me/gilshahar77"];
}

// A haptic picker, plus a duration slider while Custom is picked.
- (NSArray<PSSpecifier *> *)hapticSpecifiersForEvent:(RTAHapticEvent)event {
    PSSpecifier *haptic = [PSSpecifier preferenceSpecifierNamed:@"Haptic"
                                                         target:self
                                                            set:@selector(setHapticValue:specifier:)
                                                            get:@selector(readHapticValue:)
                                                         detail:PSListItemsController.class
                                                           cell:PSLinkListCell
                                                           edit:nil];
    [haptic setValues:RTAHapticValues() titles:RTAHapticTitles()];
    [haptic setProperty:@(event) forKey:RTAHapticEventProperty];

    if (RTAHapticForEvent(event) != RTAHapticCustom) return @[haptic];

    PSSpecifier *duration = [PSSpecifier preferenceSpecifierNamed:@"Duration"
                                                           target:self
                                                              set:@selector(setDurationValue:specifier:)
                                                              get:@selector(readDurationValue:)
                                                           detail:nil
                                                             cell:PSSliderCell
                                                             edit:nil];
    [duration setProperty:@(RTACustomHapticMinDuration) forKey:@"min"];
    [duration setProperty:@(RTACustomHapticMaxDuration) forKey:@"max"];
    [duration setProperty:@YES forKey:@"showValue"];
    [duration setProperty:@(event) forKey:RTAHapticEventProperty];

    return @[haptic, duration];
}

- (id)readEnabledValue:(PSSpecifier *)specifier {
    return @(RTAEnabled());
}

- (void)setEnabledValue:(id)value specifier:(PSSpecifier *)specifier {
    RTASetEnabled([value boolValue]);
}

- (id)readEveryCallValue:(PSSpecifier *)specifier {
    return @(RTAConnectHapticOnEveryCall());
}

- (void)setEveryCallValue:(id)value specifier:(PSSpecifier *)specifier {
    RTASetConnectHapticOnEveryCall([value boolValue]);
}

- (id)readHapticValue:(PSSpecifier *)specifier {
    return @(RTAHapticForEvent([[specifier propertyForKey:RTAHapticEventProperty] integerValue]));
}

// Picking a haptic plays it, so the list doubles as a way to try them out.
- (void)setHapticValue:(id)value specifier:(PSSpecifier *)specifier {
    RTAHapticEvent event = [[specifier propertyForKey:RTAHapticEventProperty] integerValue];
    RTAHaptic haptic = [value integerValue];

    if (event == RTAHapticEventConnect) {
        RTASetConnectHaptic(haptic);
    } else {
        RTASetDisconnectHaptic(haptic);
    }

    RTAPlayHaptic(haptic, RTADurationForEvent(event));
    [self reloadSpecifiers];
}

- (id)readDurationValue:(PSSpecifier *)specifier {
    return @(RTADurationForEvent([[specifier propertyForKey:RTAHapticEventProperty] integerValue]));
}

// The slider reports every step while dragging, so the preview waits for it
// to settle rather than buzzing the whole way.
- (void)setDurationValue:(id)value specifier:(PSSpecifier *)specifier {
    RTAHapticEvent event = [[specifier propertyForKey:RTAHapticEventProperty] integerValue];
    double duration = round([value doubleValue]);

    if (event == RTAHapticEventConnect) {
        RTASetConnectHapticDuration(duration);
    } else {
        RTASetDisconnectHapticDuration(duration);
    }

    [NSObject cancelPreviousPerformRequestsWithTarget:self];
    [self performSelector:@selector(previewDuration:) withObject:@(duration) afterDelay:0.3];
}

- (void)previewDuration:(NSNumber *)duration {
    RTAPlayHaptic(RTAHapticCustom, duration.doubleValue);
}

@end
