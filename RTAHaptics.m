#import "RTAHaptics.h"
#import <UIKit/UIKit.h>
#import <AudioToolbox/AudioToolbox.h>

// Private, but the only way to vibrate for an arbitrary length. It ignores the
// pattern for most sounds; 1352 is one that honours it.
void AudioServicesPlaySystemSoundWithVibration(SystemSoundID soundID, id unused, NSDictionary *pattern);

NSArray<NSNumber *> *RTAHapticValues(void) {
    return @[@(RTAHapticNone), @(RTAHapticPeek), @(RTAHapticPop), @(RTAHapticNope),
             @(RTAHapticLight), @(RTAHapticMedium), @(RTAHapticHeavy),
             @(RTAHapticSuccess), @(RTAHapticWarning), @(RTAHapticError),
             @(RTAHapticCustom)];
}

NSArray<NSString *> *RTAHapticTitles(void) {
    return @[@"None", @"Peek", @"Pop", @"Nope",
             @"Light Impact", @"Medium Impact", @"Heavy Impact",
             @"Success", @"Warning", @"Error",
             @"Custom"];
}

void RTAPlayHaptic(RTAHaptic haptic, double duration) {
    switch (haptic) {
        case RTAHapticNone:
            break;

        case RTAHapticPeek:
            AudioServicesPlaySystemSound(1519);
            break;
        case RTAHapticPop:
            AudioServicesPlaySystemSound(1520);
            break;
        case RTAHapticNope:
            AudioServicesPlaySystemSound(1521);
            break;

        case RTAHapticLight:
            [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
            break;
        case RTAHapticMedium:
            [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred];
            break;
        case RTAHapticHeavy:
            [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy] impactOccurred];
            break;

        case RTAHapticSuccess:
            [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeSuccess];
            break;
        case RTAHapticWarning:
            [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeWarning];
            break;
        case RTAHapticError:
            [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeError];
            break;

        case RTAHapticCustom:
            AudioServicesPlaySystemSoundWithVibration(1352, nil, @{
                @"VibePattern": @[@YES, @(duration)],
                @"Intensity": @2
            });
            break;
    }
}
