import UIKit

/// Стеклянная панель: размытие + блик сверху + градиентная кромка + мягкая тень.
/// Настоящий Liquid Glass (iOS 26) на iOS 16 недоступен, это максимально близкая имитация.
final class GlassView: UIView {
    let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    var contentView: UIView { blur.contentView }
    var fixedRadius: CGFloat? { didSet { setNeedsLayout() } }

    private let highlight = CAGradientLayer()
    private let border = CAGradientLayer()
    private let ring = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(blur)
        blur.layer.cornerCurve = .continuous
        blur.layer.masksToBounds = true
        blur.contentView.backgroundColor = UIColor.white.withAlphaComponent(0.05)

        highlight.colors = [UIColor.white.withAlphaComponent(0.24).cgColor,
                            UIColor.white.withAlphaComponent(0.05).cgColor,
                            UIColor.clear.cgColor]
        highlight.locations = [0, 0.45, 1]
        highlight.startPoint = CGPoint(x: 0.5, y: 0)
        highlight.endPoint = CGPoint(x: 0.5, y: 1)
        blur.contentView.layer.insertSublayer(highlight, at: 0)

        border.colors = [UIColor.white.withAlphaComponent(0.65).cgColor,
                         UIColor.white.withAlphaComponent(0.08).cgColor,
                         UIColor.white.withAlphaComponent(0.28).cgColor]
        border.startPoint = CGPoint(x: 0, y: 0)
        border.endPoint = CGPoint(x: 1, y: 1)
        ring.fillColor = nil
        ring.strokeColor = UIColor.black.cgColor
        ring.lineWidth = 1
        border.mask = ring
        layer.addSublayer(border)

        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: 6)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = fixedRadius ?? min(bounds.width, bounds.height) / 2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.cornerRadius = radius
        blur.frame = bounds
        blur.layer.cornerRadius = radius
        highlight.frame = bounds
        border.frame = bounds
        ring.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: radius).cgPath
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: radius).cgPath
        CATransaction.commit()
    }
}

/// Окно, которое показывает стеклянную «линзу» под пальцем при любом касании.
final class GlassWindow: UIWindow {
    private let lens = GlassView()
    private let lensSize: CGFloat = 76

    override init(frame: CGRect) {
        super.init(frame: frame)
        lens.isUserInteractionEnabled = false
        lens.bounds = CGRect(x: 0, y: 0, width: lensSize, height: lensSize)
        lens.contentView.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        lens.alpha = 0
        lens.transform = CGAffineTransform(scaleX: 0.5, y: 0.5)
        addSubview(lens)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func sendEvent(_ event: UIEvent) {
        super.sendEvent(event)
        guard event.type == .touches, let touch = event.allTouches?.first else { return }
        let p = touch.location(in: self)
        switch touch.phase {
        case .began:
            lens.center = p
            bringSubviewToFront(lens)
            UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.7,
                           initialSpringVelocity: 0.6, options: [.allowUserInteraction]) {
                self.lens.alpha = 1
                self.lens.transform = .identity
            }
        case .moved:
            lens.center = p
        case .ended, .cancelled:
            UIView.animate(withDuration: 0.32, delay: 0, options: [.allowUserInteraction, .curveEaseOut]) {
                self.lens.alpha = 0
                self.lens.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
            } completion: { done in
                if done && self.lens.alpha == 0 { self.lens.transform = CGAffineTransform(scaleX: 0.5, y: 0.5) }
            }
        default:
            break
        }
    }
}
