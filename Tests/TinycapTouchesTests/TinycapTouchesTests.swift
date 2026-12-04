#if canImport(UIKit) && !os(watchOS)
import UIKit
import XCTest
@testable import TinycapTouches

@MainActor
final class TouchRingsTests: XCTestCase {
    private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    private let rings = TouchRings()

    private var ringLayers: [CALayer] {
        (window.layer.sublayers ?? []).filter { $0.name == TouchRings.layerName }
    }

    func testFingerDownAddsARingAtThePoint() {
        rings.began(1, at: CGPoint(x: 100, y: 200), in: window, style: .init(diameter: 60))

        XCTAssertEqual(rings.count, 1)
        XCTAssertEqual(ringLayers.count, 1)
        XCTAssertEqual(ringLayers.first?.position, CGPoint(x: 100, y: 200))
        XCTAssertEqual(ringLayers.first?.bounds.size, CGSize(width: 60, height: 60))
    }

    func testRingFollowsItsOwnFinger() {
        rings.began(1, at: CGPoint(x: 10, y: 10), in: window, style: .init())
        rings.began(2, at: CGPoint(x: 300, y: 300), in: window, style: .init())
        rings.moved(1, to: CGPoint(x: 50, y: 80))

        XCTAssertEqual(Set(ringLayers.map(\.position.x)), [50, 300])
    }

    func testLiftingOneFingerKeepsTheOther() {
        rings.began(1, at: .zero, in: window, style: .init())
        rings.began(2, at: CGPoint(x: 300, y: 300), in: window, style: .init())
        rings.ended(1, cancelled: false)

        XCTAssertEqual(rings.count, 1)
        // The lifted ring no longer follows anything.
        rings.moved(1, to: CGPoint(x: 99, y: 99))
        XCTAssertFalse(ringLayers.contains { $0.position == CGPoint(x: 99, y: 99) })
    }

    func testAFingerNeverHasTwoRings() {
        rings.began(1, at: .zero, in: window, style: .init())
        rings.began(1, at: CGPoint(x: 5, y: 5), in: window, style: .init())

        XCTAssertEqual(rings.count, 1)
    }

    func testRemoveAllClearsTheWindow() {
        rings.began(1, at: .zero, in: window, style: .init())
        rings.began(2, at: .zero, in: window, style: .init())
        rings.removeAll()

        XCTAssertEqual(rings.count, 0)
        XCTAssertTrue(ringLayers.isEmpty)
    }

    func testMovesAndLiftsForUnknownFingersAreIgnored() {
        rings.moved(7, to: .zero)
        rings.ended(7, cancelled: false)

        XCTAssertEqual(rings.count, 0)
    }
}

@MainActor
final class WindowWatcherTests: XCTestCase {
    private func observers(on window: UIWindow) -> [TouchObserver] {
        (window.gestureRecognizers ?? []).compactMap { $0 as? TouchObserver }
    }

    func testAttachesOnceAndDetachesOnStop() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let watcher = WindowWatcher(visibility: .always)
        watcher.attach(to: window)
        watcher.attach(to: window)
        XCTAssertEqual(observers(on: window).count, 1)

        watcher.stop()
        XCTAssertTrue(observers(on: window).isEmpty)
    }

    func testObserverStaysOutOfGestureRecognition() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let watcher = WindowWatcher(visibility: .always)
        watcher.attach(to: window)
        let observer = try XCTUnwrap(observers(on: window).first)
        let tap = UITapGestureRecognizer()

        XCTAssertFalse(observer.cancelsTouchesInView)
        XCTAssertFalse(observer.delaysTouchesBegan)
        XCTAssertFalse(observer.delaysTouchesEnded)
        XCTAssertFalse(observer.canPrevent(tap))
        XCTAssertFalse(observer.canBePrevented(by: tap))
    }

    func testNoRingsWhileAPasswordFieldIsEdited() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let watcher = WindowWatcher(visibility: .always)
        let password = UITextField()
        password.isSecureTextEntry = true
        let name = UITextField()

        XCTAssertTrue(watcher.shouldShow(in: window))
        watcher.beganEditing(password)
        XCTAssertFalse(watcher.shouldShow(in: window))
        // Ending some other field doesn't bring the rings back.
        watcher.endedEditing(name)
        XCTAssertFalse(watcher.shouldShow(in: window))
        watcher.endedEditing(password)
        XCTAssertTrue(watcher.shouldShow(in: window))

        watcher.beganEditing(name)
        XCTAssertTrue(watcher.shouldShow(in: window))
        // "Show password" toggles are read at touch time.
        name.isSecureTextEntry = true
        XCTAssertFalse(watcher.shouldShow(in: window))
    }

    func testEditingNotificationsReachTheWatcher() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let watcher = WindowWatcher(visibility: .always)
        watcher.start()
        defer { watcher.stop() }
        let password = UITextField()
        password.isSecureTextEntry = true

        NotificationCenter.default.post(name: UITextField.textDidBeginEditingNotification, object: password)
        XCTAssertFalse(watcher.shouldShow(in: window))
        NotificationCenter.default.post(name: UITextField.textDidEndEditingNotification, object: password)
        XCTAssertTrue(watcher.shouldShow(in: window))
    }

    func testKeyboardWindowsAreNotWatched() {
        final class FakeKeyboardWindow: UIWindow {}
        let keyboard = FakeKeyboardWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let watcher = WindowWatcher(visibility: .always)
        watcher.attach(to: keyboard)

        XCTAssertTrue(WindowWatcher.isInputWindow(keyboard))
        XCTAssertTrue(observers(on: keyboard).isEmpty)
    }

    func testStartAndStop() {
        TouchIndicators.start(showing: .always)
        XCTAssertTrue(TouchIndicators.isRunning)
        TouchIndicators.stop()
        XCTAssertFalse(TouchIndicators.isRunning)
    }
}
#endif
