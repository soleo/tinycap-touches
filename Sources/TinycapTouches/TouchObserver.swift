#if canImport(UIKit) && !os(watchOS)
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Watches every touch in one window without taking part in gesture recognition: it
/// never recognizes, never holds touches back from views, and neither blocks other
/// recognizers nor is blocked by them. A recognizer on the window sees touches before
/// any view does, so this works the same for UIKit and SwiftUI content.
final class TouchObserver: UIGestureRecognizer {
    private let rings: TouchRings
    private let shouldShow: (UIWindow) -> Bool
    /// Touches still down. When the last one lifts the recognizer fails, which lets
    /// UIKit reset it for the next touch.
    private var down = Set<ObjectIdentifier>()

    init(rings: TouchRings, shouldShow: @escaping (UIWindow) -> Bool) {
        self.rings = rings
        self.shouldShow = shouldShow
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    /// Without this, a scroll view's pan would fail this recognizer when it begins, and
    /// the ring would stop following the finger.
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let window = view as? UIWindow else { return }
        let show = shouldShow(window)
        for touch in touches {
            let id = ObjectIdentifier(touch)
            down.insert(id)
            // A trackpad or mouse pointer already shows where it is.
            guard show, touch.type == .direct || touch.type == .pencil else { continue }
            rings.began(id, at: touch.location(in: window), in: window, style: TouchIndicators.style)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let window = view as? UIWindow else { return }
        for touch in touches {
            rings.moved(ObjectIdentifier(touch), to: touch.location(in: window))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        lifted(touches, cancelled: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        lifted(touches, cancelled: true)
    }

    private func lifted(_ touches: Set<UITouch>, cancelled: Bool) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            down.remove(id)
            rings.ended(id, cancelled: cancelled)
        }
        if down.isEmpty { state = .failed }
    }

    override func reset() {
        super.reset()
        // Anything left here lost its end event; don't leave its ring on screen.
        down.forEach { rings.ended($0, cancelled: true) }
        down.removeAll()
    }
}
#endif
