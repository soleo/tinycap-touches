#if canImport(UIKit) && !os(watchOS)
import UIKit

/// Draws a ring under each finger, so taps and drags show up when the screen is
/// recorded or mirrored. A cable capture carries only the picture, so the rings have
/// to be drawn by the app itself.
///
/// Call `start()` once, early in the app's life:
///
///     #if DEBUG
///     TouchIndicators.start()
///     #endif
@MainActor
public enum TouchIndicators {
    /// When the rings are drawn.
    public enum Visibility: Sendable {
        /// Only while the screen is being recorded or mirrored: by Tinycap or QuickTime
        /// over a cable, by iOS's own screen recording, or over AirPlay.
        case whileScreenIsCaptured
        /// Whenever a finger is down.
        case always
    }

    /// How a ring looks.
    public struct Style {
        public var color: UIColor
        /// In points. 44 is about the size of a fingertip.
        public var diameter: CGFloat

        public init(color: UIColor = .systemYellow, diameter: CGFloat = 44) {
            self.color = color
            self.diameter = diameter
        }
    }

    /// Applies to rings drawn from now on.
    public static var style = Style()

    public static var isRunning: Bool { watcher != nil }

    private static var watcher: WindowWatcher?

    /// Starts drawing rings in every window of the app, including windows that open
    /// later. Calling it again changes `visibility`.
    public static func start(showing visibility: Visibility = .whileScreenIsCaptured) {
        if let watcher {
            watcher.visibility = visibility
            return
        }
        let watcher = WindowWatcher(visibility: visibility)
        watcher.start()
        self.watcher = watcher
    }

    /// Stops drawing rings and removes the ones on screen.
    public static func stop() {
        watcher?.stop()
        watcher = nil
    }
}

/// Puts a `TouchObserver` on each of the app's windows.
@MainActor
final class WindowWatcher {
    var visibility: TouchIndicators.Visibility
    private let rings = TouchRings()
    private var observers: [WeakObserver] = []
    private var token: NSObjectProtocol?

    private struct WeakObserver {
        weak var observer: TouchObserver?
    }

    init(visibility: TouchIndicators.Visibility) {
        self.visibility = visibility
    }

    func start() {
        token = NotificationCenter.default.addObserver(
            forName: UIWindow.didBecomeVisibleNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let window = note.object as? UIWindow else { return }
            MainActor.assumeIsolated { self?.attach(to: window) }
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let scene = scene as? UIWindowScene else { continue }
            scene.windows.forEach(attach)
        }
    }

    func stop() {
        if let token { NotificationCenter.default.removeObserver(token) }
        token = nil
        for observer in observers.compactMap(\.observer) {
            observer.view?.removeGestureRecognizer(observer)
        }
        observers.removeAll()
        rings.removeAll()
    }

    func attach(to window: UIWindow) {
        guard window.gestureRecognizers?.contains(where: { $0 is TouchObserver }) != true else { return }
        let observer = TouchObserver(rings: rings) { [weak self] window in
            guard let self else { return false }
            return self.visibility == .always || Self.isCaptured(window)
        }
        window.addGestureRecognizer(observer)
        observers.removeAll { $0.observer == nil }
        observers.append(WeakObserver(observer: observer))
    }

    private static func isCaptured(_ window: UIWindow) -> Bool {
        if #available(iOS 17.0, *) {
            return window.traitCollection.sceneCaptureState == .active
        }
        return window.screen.isCaptured
    }
}
#endif
