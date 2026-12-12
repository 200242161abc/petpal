import SwiftUI
import CoreLocation
import CoreMotion
import UIKit

// MARK: - 缺哪个权限

enum PermissionIssue: String, Identifiable, CaseIterable {
    case location
    case motion

    var id: String { rawValue }

    var title: String {
        switch self {
        case .location: return "定位没打开"
        case .motion: return "「运动与健身」没打开"
        }
    }

    var detail: String {
        switch self {
        case .location: return "拿不到当地天气，天气播报和每日成长加成都会停。"
        case .motion: return "步数会一直是 0，赚不到积分，也就喂不了饭。"
        }
    }

    var systemImage: String {
        switch self {
        case .location: return "location.slash.fill"
        case .motion: return "figure.walk.circle.fill"
        }
    }
}

// MARK: - 权限中心

/// 负责检查定位与运动权限；被拒绝时提示，并替用户打开本 App 的设置页。
/// iOS 不允许直接跳到「定位」子页面，只能打开本 App 的设置页，所以这里跳过去后要接着引导。
final class PermissionCenter: ObservableObject {

    static let shared = PermissionCenter()

    @Published private(set) var issues: [PermissionIssue] = []

    private let manager = CLLocationManager()
    private let autoKey = "petpal.permission.autoOpenAt"

    private init() {}

    var locationDenied: Bool {
        let status = manager.authorizationStatus
        return status == .denied || status == .restricted
    }

    var motionDenied: Bool {
        let status = CMMotionActivityManager.authorizationStatus()
        return status == .denied || status == .restricted
    }

    var locationUndetermined: Bool {
        manager.authorizationStatus == .notDetermined
    }

    func refresh() {
        var list: [PermissionIssue] = []
        if locationDenied { list.append(.location) }
        if motionDenied { list.append(.motion) }
        if list != issues { issues = list }
    }

    /// 还没问过就触发系统弹窗，别一上来就把人丢到设置里
    func askIfUndetermined() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    /// 明确被拒绝时自动打开设置页；6 小时内只自动跳一次，避免每次回前台都弹走
    func autoOpenSettingsIfNeeded() {
        guard !issues.isEmpty else { return }
        let now = Date().timeIntervalSince1970
        let last = UserDefaults.standard.double(forKey: autoKey)
        guard now - last > 6 * 3600 else { return }
        UserDefaults.standard.set(now, forKey: autoKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            self.openSettings()
        }
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - 提示卡片

struct PermissionCard: View {

    let issues: [PermissionIssue]
    let onOpen: () -> Void

    private let amber = Color(red: 0.98, green: 0.72, blue: 0.32)

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(issues) { issue in
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: issue.systemImage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(amber)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(issue.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text(issue.detail)
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.sub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Button(action: onOpen) {
                Text("去设置里开启")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(red: 0.15, green: 0.10, blue: 0.05))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color(red: 0.98, green: 0.80, blue: 0.46), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(amber.opacity(0.45), lineWidth: 1)
        )
    }
}
