# RaiseToAnswer

Answer an incoming call by raising the phone to your ear. No tapping, no sliding.

This is a revival of [RaiseToAnswer by MohammadAG](https://github.com/MohammadAG/iOS-RaiseToAnswer), which I used years ago and missed ever since. Same idea, rewritten for modern iOS.

Tested on iOS 16.1.1 with Dopamine (rootless), with both carrier calls and CallKit calls.

## Settings

The tweak adds a pane to Settings called RaiseToAnswer:

- **Enabled**
- **Call Connected haptic**, so you know the call was picked up before you start talking. By default it only plays for calls answered by raising; turn on Every Call to feel every call connect.
- **Call Ended haptic**, for when a connected call hangs up.

Each haptic can be one of the system ones (Peek, Pop, impacts, and so on), and plays as you pick it. Custom adds a slider for a plain vibration of any length.

A call that comes in while you are already on another one is never answered this way. The phone is at your ear anyway, and you might want to say something to the first caller before deciding.

## How it works

Like the original, it borrows `CKRaiseGesture` from ChatKit, the recognizer behind Messages' Raise to Listen. It already knows the difference between lifting the phone to your head and the phone just lying near something, so putting it in a pocket or face down on a table while it rings does not answer.

The gesture has two halves: the motion of a lift, and then the proximity sensor reporting something near. The catch on modern iOS is that the proximity sensor is only switched on for, and only reports to, the app in front. On the lock screen the call screen is in front and things mostly work. When the phone is unlocked and the call shows up as a banner over another app, the gesture sees the lift but never hears about your ear.

So there are two parts:

1. **InCallService**, the app that shows the call. While a call rings it runs the raise gesture, and once the gesture is recognized it answers through `-[TUCallCenter answerCall:]`.

2. **SpringBoard**, which owns the proximity sensor. While a call rings it asks `SBProximitySensorManager` to keep the sensor on and relays every near and far change to InCallService over Darwin notifications, which feeds them to the gesture. It also plays the connect and end haptics, since it sees every call.

Both only do anything while a call is ringing, so nothing runs between calls.

Settings live in `/var/jb/var/mobile/Library/Preferences/com.gilshahar7.raisetoanswer.plist`, because InCallService is sandboxed and cannot read the usual preferences folder.

## Building

Needs [Theos](https://theos.dev).

```
make package FINALPACKAGE=1
```

Then install the deb from `packages/` and respring.

## Testing without a phone call

`tester/` is a tiny app that fakes an incoming call through CallKit. Open Call Tester, tap Ring in 5 seconds, then lock the phone or switch apps. `tester/ring.sh` does the same over ssh, for a host named `iphone`.

## License

MIT
