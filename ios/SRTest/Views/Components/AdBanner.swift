import GoogleMobileAds
import SwiftUI
import UIKit

enum AdStatus: String {
    case loading
    case loaded
    case failed
}

/// Puente UIKit → SwiftUI para el banner oficial de Google Mobile Ads (320×50).
struct AdBanner: UIViewRepresentable {
    @Binding var status: AdStatus

    func makeCoordinator() -> Coordinator {
        Coordinator(status: $status)
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AdConfig.bannerUnitID
        banner.rootViewController = Self.rootViewController()
        banner.delegate = context.coordinator
        if !AdConfig.isRunningForPreviews {
            banner.load(Request())
        }
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        context.coordinator.status = $status
        if uiView.rootViewController == nil {
            uiView.rootViewController = Self.rootViewController()
        }
    }

    private static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .rootViewController
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        var status: Binding<AdStatus>

        init(status: Binding<AdStatus>) {
            self.status = status
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            status.wrappedValue = .loaded
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            status.wrappedValue = .failed
        }
    }
}
