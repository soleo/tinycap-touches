#if canImport(UIKit) && !os(watchOS)
import UIKit

/// The rings on screen, one per finger that is down. A ring is a layer on top of the
/// touched window's own layer: it needs no extra window or view, can't take touches,
/// and turns with the window.
@MainActor
final class TouchRings {
    static let layerName = "TinycapTouches.ring"

    private var rings: [AnyHashable: CAShapeLayer] = [:]

    /// Fingers currently shown.
    var count: Int { rings.count }

    func began(_ id: AnyHashable, at point: CGPoint, in window: UIWindow, style: TouchIndicators.Style) {
        ended(id, cancelled: true)
        let color = style.color.resolvedColor(with: window.traitCollection)
        let ring = CAShapeLayer()
        ring.name = Self.layerName
        ring.bounds = CGRect(x: 0, y: 0, width: style.diameter, height: style.diameter)
        ring.position = point
        ring.path = CGPath(ellipseIn: ring.bounds.insetBy(dx: 1.5, dy: 1.5), transform: nil)
        ring.fillColor = color.withAlphaComponent(0.35).cgColor
        ring.strokeColor = color.cgColor
        ring.lineWidth = 3
        ring.zPosition = .greatestFiniteMagnitude
        window.layer.addSublayer(ring)
        rings[id] = ring

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.4
        scale.toValue = 1
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        let appear = CAAnimationGroup()
        appear.animations = [scale, fade]
        appear.duration = 0.12
        appear.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ring.add(appear, forKey: "appear")
    }

    func moved(_ id: AnyHashable, to point: CGPoint) {
        guard let ring = rings[id] else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ring.position = point
        CATransaction.commit()
    }

    /// The finger lifted: the ring grows and fades where it was. A cancelled touch
    /// (the system took it over) just fades.
    func ended(_ id: AnyHashable, cancelled: Bool) {
        guard let ring = rings.removeValue(forKey: id) else { return }
        let from = ring.presentation()?.opacity ?? 1
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = from
        fade.toValue = 0
        let leave = CAAnimationGroup()
        leave.animations = [fade]
        if !cancelled {
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = 1
            scale.toValue = 1.5
            leave.animations?.append(scale)
        }
        leave.duration = 0.3
        leave.timingFunction = CAMediaTimingFunction(name: .easeOut)

        CATransaction.begin()
        CATransaction.setCompletionBlock { ring.removeFromSuperlayer() }
        ring.opacity = 0
        ring.add(leave, forKey: "leave")
        CATransaction.commit()
    }

    func removeAll() {
        rings.values.forEach { $0.removeFromSuperlayer() }
        rings.removeAll()
    }
}
#endif
