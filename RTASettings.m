#import "RTASettings.h"

// Under the jailbreak root rather than /var/mobile/Library/Preferences, which
// the sandbox keeps InCallService out of. Read straight from disk on every call
// instead of through CFPreferences, which caches across processes and would
// leave a change made in Settings unseen until a respring.
static NSString *const RTASettingsPath = @"/var/jb/var/mobile/Library/Preferences/com.gilshahar7.raisetoanswer.plist";

static NSString *const RTAEnabledKey = @"Enabled";
static NSString *const RTAConnectHapticKey = @"ConnectHaptic";
static NSString *const RTAConnectHapticOnEveryCallKey = @"ConnectHapticOnEveryCall";
static NSString *const RTAConnectHapticDurationKey = @"ConnectHapticDuration";
static NSString *const RTADisconnectHapticKey = @"DisconnectHaptic";
static NSString *const RTADisconnectHapticDurationKey = @"DisconnectHapticDuration";

double const RTACustomHapticMinDuration = 10;
double const RTACustomHapticMaxDuration = 500;

static double const RTACustomHapticDefaultDuration = 100;

static id RTAValue(NSString *key) {
    return [NSDictionary dictionaryWithContentsOfFile:RTASettingsPath][key];
}

static void RTASetValue(NSString *key, id value) {
    NSMutableDictionary *settings = [[NSDictionary dictionaryWithContentsOfFile:RTASettingsPath] mutableCopy] ?: [NSMutableDictionary dictionary];
    settings[key] = value;
    [settings writeToFile:RTASettingsPath atomically:YES];
}

BOOL RTAEnabled(void) {
    id value = RTAValue(RTAEnabledKey);
    return value ? [value boolValue] : YES;
}

RTAHaptic RTAConnectHaptic(void) {
    id value = RTAValue(RTAConnectHapticKey);
    return value ? [value integerValue] : RTAHapticPop;
}

BOOL RTAConnectHapticOnEveryCall(void) {
    return [RTAValue(RTAConnectHapticOnEveryCallKey) boolValue];
}

double RTAConnectHapticDuration(void) {
    id value = RTAValue(RTAConnectHapticDurationKey);
    return value ? [value doubleValue] : RTACustomHapticDefaultDuration;
}

RTAHaptic RTADisconnectHaptic(void) {
    id value = RTAValue(RTADisconnectHapticKey);
    return value ? [value integerValue] : RTAHapticNone;
}

double RTADisconnectHapticDuration(void) {
    id value = RTAValue(RTADisconnectHapticDurationKey);
    return value ? [value doubleValue] : RTACustomHapticDefaultDuration;
}

void RTASetEnabled(BOOL enabled) {
    RTASetValue(RTAEnabledKey, @(enabled));
}

void RTASetConnectHaptic(RTAHaptic haptic) {
    RTASetValue(RTAConnectHapticKey, @(haptic));
}

void RTASetConnectHapticOnEveryCall(BOOL everyCall) {
    RTASetValue(RTAConnectHapticOnEveryCallKey, @(everyCall));
}

void RTASetConnectHapticDuration(double duration) {
    RTASetValue(RTAConnectHapticDurationKey, @(duration));
}

void RTASetDisconnectHaptic(RTAHaptic haptic) {
    RTASetValue(RTADisconnectHapticKey, @(haptic));
}

void RTASetDisconnectHapticDuration(double duration) {
    RTASetValue(RTADisconnectHapticDurationKey, @(duration));
}
