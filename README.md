# TinycapTouches

Shows taps and drags in recordings of your iOS app.

When [Tinycap](https://github.com/soleo/tinycap) or QuickTime records an iPhone or iPad over a cable, the Mac gets only the picture. It can't tell where a finger was, and iOS has no setting that shows touches. TinycapTouches draws a ring under each finger inside your app, so the rings are part of the picture and end up in the recording.

- A ring appears when a finger touches down, follows it while it drags, and grows and fades when it lifts.
- Each finger gets its own ring, so pinches and other multi-touch gestures are visible.
- By default the rings are drawn only while the screen is being recorded or mirrored. The rest of the time the app looks as usual.
- Works with UIKit and SwiftUI. It doesn't change how touches reach your views.

Needs iOS 15 or later.

## Install

In Xcode, choose **File › Add Package Dependencies…** and enter:

```
https://github.com/soleo/tinycap-touches
```

Or in `Package.swift`:

```swift
.package(url: "https://github.com/soleo/tinycap-touches", from: "0.1.0")
```

## Use

Call `start()` once when the app launches. Keep it to debug builds unless you want the rings in the build you ship.

SwiftUI:

```swift
import SwiftUI
import TinycapTouches

@main
struct MyApp: App {
    init() {
        #if DEBUG
        TouchIndicators.start()
        #endif
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

UIKit:

```swift
import TinycapTouches

func application(_ application: UIApplication,
                 didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    #if DEBUG
    TouchIndicators.start()
    #endif
    return true
}
```

## Options

```swift
// Draw the rings all the time, not only while the screen is recorded or mirrored.
TouchIndicators.start(showing: .always)

// Change the look. The default is a 44-point yellow ring, like Tinycap's click
// highlight on the Mac.
TouchIndicators.style = .init(color: .systemPink, diameter: 56)

// Turn it off again.
TouchIndicators.stop()
```

"Recorded or mirrored" covers a cable capture by Tinycap or QuickTime, iOS's own screen recording, and AirPlay.

## What it can't show

- Touches outside your app: the Home Screen, Control Center, other apps, and system sheets such as the share sheet or a permission alert.
- Taps on the system keyboard. Rings over the keys would show what was typed, so keyboard windows are never watched.
- Anything while a password field is being edited. All rings are off until editing ends, so a recording can't give a password away. This covers `UITextField` and SwiftUI's `SecureField`; a PIN pad you draw yourself is not detected, so call `TouchIndicators.stop()` around it.
- A trackpad or mouse pointer on iPad. iOS already draws that pointer.

## How it works

`start()` adds a gesture recognizer to each of the app's windows, and to windows that open later. The recognizer never recognizes anything: it only watches touches go by, and is set up so it can't delay touches, block other recognizers or be blocked by them. Each ring is a layer on top of the touched window, so there is no extra window or view and nothing that could take a touch.

## Tests

```bash
xcodebuild test -scheme TinycapTouches -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

## License

MIT. See [LICENSE](LICENSE).
