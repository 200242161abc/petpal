import SwiftUI
import UIKit

// MARK: - 配色

enum Palette {
    static let bg = Color(red: 0.09, green: 0.07, blue: 0.06)
    static let card = Color.white.opacity(0.055)
    static let stroke = Color.white.opacity(0.10)
    static let text = Color(red: 0.97, green: 0.95, blue: 0.91)
    static let sub = Color(red: 0.97, green: 0.95, blue: 0.91).opacity(0.50)

    static let hunger = Color(red: 0.95, green: 0.65, blue: 0.30)
    static let mood = Color(red: 0.92, green: 0.48, blue: 0.44)
    static let energy = Color(red: 0.47, green: 0.66, blue: 0.86)
    static let clean = Color(red: 0.52, green: 0.79, blue: 0.78)
}

// MARK: - 毛玻璃卡片

struct GlassCard: ViewModifier {
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.32), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.35), radius: 16, x: 0, y: 10)
    }
}

extension View {
    func glassCard(radius: CGFloat = 22) -> some View {
        modifier(GlassCard(radius: radius))
    }
}

// MARK: - 数值条

struct StatBar: View {
    let icon: String
    let title: String
    let value: Double
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(tint)
                .frame(width: 16)

            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.sub)
                .frame(width: 30, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.75), tint],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(5, geo.size.width * CGFloat(min(1, max(0, value)))))
                }
            }
            .frame(height: 7)
            .animation(.easeOut(duration: 0.35), value: value)

            Text("\(Int(value * 100))")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(tint.opacity(0.9))
                .monospacedDigit()
                .frame(width: 26, alignment: .trailing)
        }
    }
}

// MARK: - 操作按钮（毛玻璃）

struct ActionButton: View {
    let icon: String
    let title: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(tint.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(tint.opacity(0.35), lineWidth: 1)
            )
            .foregroundColor(tint)
        }
        .buttonStyle(PressableButtonStyle())
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - 触感反馈

enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warn() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
