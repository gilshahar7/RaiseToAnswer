#import "RTAHaptics.h"

extern double const RTACustomHapticMinDuration;
extern double const RTACustomHapticMaxDuration;

BOOL RTAEnabled(void);

RTAHaptic RTAConnectHaptic(void);
BOOL RTAConnectHapticOnEveryCall(void);
double RTAConnectHapticDuration(void);

RTAHaptic RTADisconnectHaptic(void);
double RTADisconnectHapticDuration(void);

void RTASetEnabled(BOOL enabled);

void RTASetConnectHaptic(RTAHaptic haptic);
void RTASetConnectHapticOnEveryCall(BOOL everyCall);
void RTASetConnectHapticDuration(double duration);

void RTASetDisconnectHaptic(RTAHaptic haptic);
void RTASetDisconnectHapticDuration(double duration);
