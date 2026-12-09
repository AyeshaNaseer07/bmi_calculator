import Foundation
import UIKit
import google_mobile_ads

/// Native ad for every native placement (factoryId "bmiNative"): media on top,
/// then [icon] [headline / body], then a full-width call to action, with an
/// "Ad" badge over the media.
class BmiNativeAdFactory: NSObject, FLTNativeAdFactory {

  private static let headlineColor = UIColor(red: 0x1A / 255, green: 0x1A / 255, blue: 0x1A / 255, alpha: 1)
  private static let mutedText = UIColor(red: 0x6B / 255, green: 0x72 / 255, blue: 0x80 / 255, alpha: 1)
  private static let cornerRadius: CGFloat = 18
  private static let ctaSideInset: CGFloat = 14
  private static let ctaHeight: CGFloat = 50
  private static let ctaBottomInset: CGFloat = 8
  /// AdChoices distance from the top/right edges; >= 0.3 x corner radius so the curve never crops it.
  private static let adChoicesInset: CGFloat = 8

  func createNativeAd(_ nativeAd: NativeAd, customOptions: [AnyHashable: Any]?) -> NativeAdView? {
    // The ad view stays square and unclipped so the AdChoices icon is never
    // cropped. Rounded corners, background and clipping live on `card`.
    // Flutter passes the home-indicator height; the indicator only needs
    // ~13pt of clearance, so the button keeps just over half of it.
    let bottomInset = CGFloat((customOptions?["bottomInset"] as? NSNumber)?.doubleValue ?? 0) * 0.55
    let adView = NativeAdView()
    adView.backgroundColor = .clear
    adView.clipsToBounds = false
    adView.layer.masksToBounds = false

    let card = UIView()
    card.translatesAutoresizingMaskIntoConstraints = false
    card.backgroundColor = .white
    card.layer.cornerRadius = Self.cornerRadius
    card.layer.borderWidth = 1
    card.layer.borderColor = UIColor(white: 0, alpha: 0.08).cgColor
    card.clipsToBounds = true
    adView.addSubview(card)

    let mediaView = MediaView()
    mediaView.translatesAutoresizingMaskIntoConstraints = false
    mediaView.contentMode = .scaleAspectFill
    mediaView.clipsToBounds = true
    mediaView.setContentHuggingPriority(.defaultLow, for: .vertical)
    mediaView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
    mediaView.mediaContent = nativeAd.mediaContent
    adView.mediaView = mediaView

    let iconView = UIImageView()
    iconView.translatesAutoresizingMaskIntoConstraints = false
    iconView.contentMode = .scaleAspectFill
    iconView.layer.cornerRadius = 10
    iconView.clipsToBounds = true
    if let image = nativeAd.icon?.image {
      iconView.image = image
      iconView.isHidden = false
    } else {
      iconView.isHidden = true
    }
    adView.iconView = iconView

    let headlineLabel = UILabel()
    headlineLabel.text = nativeAd.headline
    headlineLabel.font = .boldSystemFont(ofSize: 16)
    headlineLabel.textColor = Self.headlineColor
    headlineLabel.numberOfLines = 1
    headlineLabel.lineBreakMode = .byTruncatingTail
    adView.headlineView = headlineLabel

    let bodyLabel = UILabel()
    bodyLabel.text = nativeAd.body
    bodyLabel.font = .systemFont(ofSize: 12)
    bodyLabel.textColor = Self.mutedText
    bodyLabel.numberOfLines = 2
    bodyLabel.lineBreakMode = .byTruncatingTail
    bodyLabel.isHidden = (nativeAd.body ?? "").isEmpty
    adView.bodyView = bodyLabel

    let textStack = UIStackView(arrangedSubviews: [headlineLabel, bodyLabel])
    textStack.translatesAutoresizingMaskIntoConstraints = false
    textStack.axis = .vertical
    textStack.alignment = .leading
    textStack.spacing = 2

    let ctaButton = BmiGradientButton()
    ctaButton.translatesAutoresizingMaskIntoConstraints = false
    ctaButton.setTitle(nativeAd.callToAction, for: .normal)
    ctaButton.setTitleColor(.white, for: .normal)
    ctaButton.titleLabel?.font = .boldSystemFont(ofSize: 16)
    // The SDK handles the click on the ad view itself.
    ctaButton.isUserInteractionEnabled = false
    ctaButton.isHidden = nativeAd.callToAction == nil
    adView.callToActionView = ctaButton

    let badge = BmiPaddedLabel(insets: UIEdgeInsets(top: 1, left: 6, bottom: 1, right: 6))
    badge.translatesAutoresizingMaskIntoConstraints = false
    badge.text = "Ad"
    badge.font = .systemFont(ofSize: 10, weight: .semibold)
    // No background; grey text, like the full-screen ad.
    badge.textColor = Self.mutedText
    badge.backgroundColor = .clear
    badge.layer.cornerRadius = 6
    badge.clipsToBounds = true

    card.addSubview(mediaView)
    card.addSubview(iconView)
    card.addSubview(textStack)
    card.addSubview(ctaButton)
    card.addSubview(badge)

    // AdChoices: top-right, inset, added to adView (not the clipped card) and
    // last so nothing covers it; no size constraints, it sizes itself.
    let adChoicesView = AdChoicesView()
    adChoicesView.translatesAutoresizingMaskIntoConstraints = false
    adView.addSubview(adChoicesView)
    adView.adChoicesView = adChoicesView

    let textLeading = iconView.isHidden
      ? textStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14)
      : textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10)

    NSLayoutConstraint.activate([
      card.topAnchor.constraint(equalTo: adView.topAnchor),
      card.leadingAnchor.constraint(equalTo: adView.leadingAnchor),
      card.trailingAnchor.constraint(equalTo: adView.trailingAnchor),
      card.bottomAnchor.constraint(equalTo: adView.bottomAnchor),

      mediaView.topAnchor.constraint(equalTo: card.topAnchor),
      mediaView.leadingAnchor.constraint(equalTo: card.leadingAnchor),
      mediaView.trailingAnchor.constraint(equalTo: card.trailingAnchor),

      iconView.topAnchor.constraint(equalTo: mediaView.bottomAnchor, constant: 12),
      iconView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
      iconView.widthAnchor.constraint(equalToConstant: 48),
      iconView.heightAnchor.constraint(equalToConstant: 48),

      textLeading,
      textStack.centerYAnchor.constraint(equalTo: iconView.centerYAnchor),
      textStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),

      ctaButton.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 12),
      // Same side insets as the text above it.
      ctaButton.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: Self.ctaSideInset),
      ctaButton.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -Self.ctaSideInset),
      ctaButton.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -(Self.ctaBottomInset + bottomInset)),
      ctaButton.heightAnchor.constraint(equalToConstant: Self.ctaHeight),

      badge.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
      badge.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),

      adChoicesView.topAnchor.constraint(equalTo: adView.topAnchor, constant: Self.adChoicesInset),
      adChoicesView.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -Self.adChoicesInset),
    ])

    adView.nativeAd = nativeAd
    return adView
  }
}

/// The app's CTA button look (AppColors.ctaGradient): teal to blue, left to right.
final class BmiGradientButton: UIButton {
  private let gradient = CAGradientLayer()

  init() {
    super.init(frame: .zero)
    gradient.colors = [
      UIColor(red: 0x33 / 255, green: 0xD3 / 255, blue: 0xAB / 255, alpha: 1).cgColor,
      UIColor(red: 0x12 / 255, green: 0x8A / 255, blue: 0xDB / 255, alpha: 1).cgColor,
    ]
    gradient.startPoint = CGPoint(x: 0, y: 0.5)
    gradient.endPoint = CGPoint(x: 1, y: 0.5)
    layer.insertSublayer(gradient, at: 0)
    clipsToBounds = true
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    gradient.frame = bounds
    layer.cornerRadius = bounds.height / 2
  }
}

private final class BmiPaddedLabel: UILabel {
  private let insets: UIEdgeInsets

  init(insets: UIEdgeInsets) {
    self.insets = insets
    super.init(frame: .zero)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func drawText(in rect: CGRect) {
    super.drawText(in: rect.inset(by: insets))
  }

  override var intrinsicContentSize: CGSize {
    let size = super.intrinsicContentSize
    return CGSize(width: size.width + insets.left + insets.right,
                  height: size.height + insets.top + insets.bottom)
  }
}
