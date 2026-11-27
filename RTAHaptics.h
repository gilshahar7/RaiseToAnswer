#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, RTAHaptic) {
    RTAHapticNone,
    RTAHapticPeek,
    RTAHapticPop,
    RTAHapticNope,
    RTAHapticLight,
    RTAHapticMedium,
    RTAHapticHeavy,
    RTAHapticSuccess,
    RTAHapticWarning,
    RTAHapticError,
    RTAHapticCustom,
};

NSArray<NSNumber *> *RTAHapticValues(void);
NSArray<NSString *> *RTAHapticTitles(void);

// duration is in milliseconds and only used by RTAHapticCustom.
void RTAPlayHaptic(RTAHaptic haptic, double duration);
