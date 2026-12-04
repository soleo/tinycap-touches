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
    private var tokens: [NSObjectProtocol] = []
    /// The text field being typed in, if any. While it is a password field no rings
    /// are drawn, so a recording can't show which keys were tapped.
    private weak var editingField: UITextField?

    private struct WeakObserver {
        weak var observer: TouchObserver?
    }

    init(visibility: TouchIndicators.Visibility) {
        self.visibility = visibility
    }

    func start() {
        let center = NotificationCenter.default
        tokens.append(center.addObserver(
            forName: UIWindow.didBecomeVisibleNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let window = note.object as? UIWindow else { return }
            MainActor.assumeIsolated { self?.attach(to: window) }
        })
        tokens.append(center.addObserver(
            forName: UITextField.textDidBeginEditingNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let field = note.object as? UITextField else { return }
            MainActor.assumeIsolated { self?.beganEditing(field) }
        })
        tokens.append(center.addObserver(
            forName: UITextField.textDidEndEditingNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let field = note.object as? UITextField else { return }
            MainActor.assumeIsolated { self?.endedEditing(field) }
        })
        for scene in UIApplication.shared.connectedScenes {
            guard let scene = scene as? UIWindowScene else { continue }
            scene.windows.forEach(attach)
        }
    }

    func stop() {
        tokens.forEach(NotificationCenter.default.removeObserver)
        tokens.removeAll()
        editingField = nil
        for observer in observers.compactMap(\.observer) {
            observer.view?.removeGestureRecognizer(observer)
        }
        observers.removeAll()
        rings.removeAll()
    }

    func attach(to window: UIWindow) {
        guard !Self.isInputWindow(window),
              window.gestureRecognizers?.contains(where: { $0 is TouchObserver }) != true else { return }
        let observer = TouchObserver(rings: rings) { [weak self] window in
            self?.shouldShow(in: window) ?? false
        }
        window.addGestureRecognizer(observer)
        observers.removeAll { $0.observer == nil }
        observers.append(WeakObserver(observer: observer))
    }

    func shouldShow(in window: UIWindow) -> Bool {
        if editingField?.isSecureTextEntry == true { return false }
        return visibility == .always || Self.isCaptured(window)
    }

    func beganEditing(_ field: UITextField) {
        editingField = field
        if field.isSecureTextEntry { rings.removeAll() }
    }

    func endedEditing(_ field: UITextField) {
        if editingField === field { editingField = nil }
    }

    /// The system's keyboard and text-input windows. Rings over a keyboard would show
    /// what was typed, so these windows are never watched.
    static func isInputWindow(_ window: UIWindow) -> Bool {
        let name = NSStringFromClass(type(of: window))
        return name.contains("Keyboard") || name.contains("TextEffects")
    }

    private static func isCaptured(_ window: UIWindow) -> Bool {
        if #available(iOS 17.0, *) {
            return window.traitCollection.sceneCaptureState == .active
        }
        return window.screen.isCaptured
    }
}
#endif
