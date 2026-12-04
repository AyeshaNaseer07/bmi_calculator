import Foundation
import UIKit
import google_mobile_ads

/// Full-screen native ad (factoryId "bmiFullScreenNative"): black canvas with
/// the media filling the screen, then [icon] [headline / body] and a
/// full-width call to action pinned to the bottom, with an "Ad" badge.
class BmiFullScreenNativeAdFactory: NSObject, FLTNativeAdFactory {

  private static let accent = UIColor(red: 0x2E / 255, green: 0xC4 / 255, blue: 0xB6 / 255, alpha: 1)
  /// AdChoices distance from the top/right edges, so it is never flush or cropped.
  private static let adChoicesInset: CGFloat = 10

  func createNativeAd(_ nativeAd: NativeAd, customOptions: [AnyHashable: Any]?) -> NativeAdView? {
    let adView = NativeAdView()
    adView.backgroundColor = .black
    adView.clipsToBounds = false
    adView.layer.masksToBounds = false

    // Media fills everything above the info block.
    let mediaView = MediaView()
    mediaView.translatesAutoresizingMaskIntoConstraints = false
    mediaView.contentMode = .scaleAspectFit
    mediaView.clipsToBounds = true
    mediaView.setContentHuggingPriority(.defaultLow, for: .vertical)
    mediaView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
    mediaView.mediaContent = nativeAd.mediaContent
    adView.mediaView = mediaView
    adView.addSubview(mediaView)

    let info = UIView()
    info.translatesAutoresizingMaskIntoConstraints = false
    info.backgroundColor = .black
    adView.addSubview(info)

    let iconView = UIImageView()
    iconView.translatesAutoresizingMaskIntoConstraints = false
    iconView.contentMode = .scaleAspectFill
    iconView.layer.cornerRadius = 12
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
    headlineLabel.font = .boldSystemFont(ofSize: 18)
    headlineLabel.textColor = .white
    headlineLabel.numberOfLines = 1
    headlineLabel.lineBreakMode = .byTruncatingTail
    adView.headlineView = headlineLabel

    let bodyLabel = UILabel()
    bodyLabel.text = nativeAd.body
    bodyLabel.font = .systemFont(ofSize: 13)
    bodyLabel.textColor = UIColor.white.withAlphaComponent(0.7)
    bodyLabel.numberOfLines = 2
    bodyLabel.lineBreakMode = .byTruncatingTail
    bodyLabel.isHidden = (nativeAd.body ?? "").isEmpty
    adView.bodyView = bodyLabel

    let badge = BmiFullScreenPaddedLabel(insets: UIEdgeInsets(top: 1, left: 6, bottom: 1, right: 6))
    badge.translatesAutoresizingMaskIntoConstraints = false
    badge.text = "Ad"
    badge.font = .systemFont(ofSize: 10, weight: .semibold)
    badge.textColor = .white
    badge.backgroundColor = Self.accent
    badge.layer.cornerRadius = 6
    badge.clipsToBounds = true
    badge.setContentHuggingPriority(.required, for: .horizontal)

    let headlineRow = UIStackView(arrangedSubviews: [badge, headlineLabel])
    headlineRow.axis = .horizontal
    headlineRow.alignment = .center
    headlineRow.spacing = 8

    let textStack = UIStackView(arrangedSubviews: [headlineRow, bodyLabel])
    textStack.translatesAutoresizingMaskIntoConstraints = false
    textStack.axis = .vertical
    textStack.alignment = .fill
    textStack.spacing = 4
    info.addSubview(iconView)
    info.addSubview(textStack)

    let ctaButton = BmiGradientButton()
    ctaButton.translatesAutoresizingMaskIntoConstraints = false
    ctaButton.setTitle(nativeAd.callToAction, for: .normal)
    ctaButton.setTitleColor(.white, for: .normal)
    ctaButton.titleLabel?.font = .boldSystemFont(ofSize: 18)
    // The SDK handles the click on the ad view itself.
    ctaButton.isUserInteractionEnabled = false
    ctaButton.isHidden = nativeAd.callToAction == nil
    adView.callToActionView = ctaButton
    info.addSubview(ctaButton)

    // AdChoices: top-right over the media, inset, added last so nothing
    // covers it; no size constraints, it sizes itself.
    let adChoicesView = AdChoicesView()
    adChoicesView.translatesAutoresizingMaskIntoConstraints = false
    adView.addSubview(adChoicesView)
    adView.adChoicesView = adChoicesView

    let textLeading = iconView.isHidden
      ? textStack.leadingAnchor.constraint(equalTo: info.leadingAnchor, constant: 16)
      : textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12)

    NSLayoutConstraint.activate([
      mediaView.topAnchor.constraint(equalTo: adView.topAnchor),
      mediaView.leadingAnchor.constraint(equalTo: adView.leadingAnchor),
      mediaView.trailingAnchor.constraint(equalTo: adView.trailingAnchor),
      mediaView.bottomAnchor.constraint(equalTo: info.topAnchor),

      info.leadingAnchor.constraint(equalTo: adView.leadingAnchor),
      info.trailingAnchor.constraint(equalTo: adView.trailingAnchor),
      info.bottomAnchor.constraint(equalTo: adView.bottomAnchor),

      iconView.topAnchor.constraint(equalTo: info.topAnchor, constant: 16),
      iconView.leadingAnchor.constraint(equalTo: info.leadingAnchor, constant: 16),
      iconView.widthAnchor.constraint(equalToConstant: 56),
      iconView.heightAnchor.constraint(equalToConstant: 56),

      textLeading,
      textStack.centerYAnchor.constraint(equalTo: iconView.centerYAnchor),
      textStack.trailingAnchor.constraint(equalTo: info.trailingAnchor, constant: -16),

      ctaButton.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 16),
      ctaButton.leadingAnchor.constraint(equalTo: info.leadingAnchor, constant: 16),
      ctaButton.trailingAnchor.constraint(equalTo: info.trailingAnchor, constant: -16),
      ctaButton.bottomAnchor.constraint(equalTo: info.bottomAnchor, constant: -16),
      ctaButton.heightAnchor.constraint(equalToConstant: 52),

      adChoicesView.topAnchor.constraint(equalTo: adView.topAnchor, constant: Self.adChoicesInset),
      adChoicesView.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -Self.adChoicesInset),
    ])

    adView.nativeAd = nativeAd
    return adView
  }
}

private final class BmiFullScreenPaddedLabel: UILabel {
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
