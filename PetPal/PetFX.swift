import SwiftUI

// MARK: - 互动特效种类

enum PetFxKind: Equatable {
    case heart      // 摸一摸
    case crumb      // 吃到了
    case bubble     // 洗澡
    case star       // 成长 / 铲砂
    case zzz        // 睡觉
}

// MARK: - 单颗粒子

struct PetFxItem: Identifiable {
    let id = UUID()
    var dx: CGFloat
    var dy: CGFloat
    var scale: CGFloat
    var life: Double
    var size: CGFloat
    var spin: Double
}

// MARK: - 粒子爆发

/// 传一个自增的 trigger，就会从中心喷出一小把粒子，自己飘走淡出，不需要计时器管理。
struct PetFxBurst: View {

    var kind: PetFxKind = .heart
    var trigger: Int = 0
    var spread: CGFloat = 90

    @State private var particles: [PetFxItem] = []

    var body: some View {
        ZStack {
            ForEach(particles) { item in
                PetFxParticle(kind: kind, item: item)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, newValue in
            guard newValue > 0 else { return }
            spawn()
        }
    }

    private func spawn() {
        let count = kind == .heart ? 3 : (kind == .bubble ? 6 : 4)
        var fresh: [PetFxItem] = []
        for _ in 0..<count {
            fresh.append(
                PetFxItem(
                    dx: CGFloat.random(in: -spread / 2...spread / 2),
                    dy: -CGFloat.random(in: 34...spread + 40),
                    scale: CGFloat.random(in: 0.85...1.35),
                    life: Double.random(in: 0.8...1.4),
                    size: CGFloat.random(in: 11...19),
                    spin: Double.random(in: -25...25)
                )
            )
        }
        // 只留最近几批，避免数组越攒越大
        particles = Array(particles.suffix(16)) + fresh
    }
}

// MARK: - 单颗粒子外观

struct PetFxParticle: View {

    let kind: PetFxKind
    let item: PetFxItem

    @State private var go = false

    var body: some View {
        content
            .rotationEffect(.degrees(go ? item.spin : 0))
            .offset(x: go ? item.dx : 0, y: go ? item.dy : 0)
            .scaleEffect(go ? item.scale : 0.4)
            .opacity(go ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: item.life)) { go = true }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .heart:
            Image(systemName: "heart.fill")
                .font(.system(size: item.size, weight: .bold))
                .foregroundColor(Color(red: 0.96, green: 0.46, blue: 0.52))
        case .crumb:
            Circle()
                .fill(Color(red: 0.74, green: 0.53, blue: 0.30))
                .frame(width: item.size * 0.45, height: item.size * 0.45)
        case .bubble:
            Circle()
                .fill(Color(red: 0.62, green: 0.86, blue: 1.0).opacity(0.22))
                .frame(width: item.size * 0.55, height: item.size * 0.55)
                .overlay(
                    Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.4)
                )
        case .star:
            Image(systemName: "sparkle")
                .font(.system(size: item.size * 0.7, weight: .bold))
                .foregroundColor(Color(red: 1.0, green: 0.86, blue: 0.42))
        case .zzz:
            Text("z")
                .font(.system(size: item.size * 0.75, weight: .heavy, design: .rounded))
                .foregroundColor(.white.opacity(0.75))
        }
    }
}

// MARK: - 会呼吸的宠物

/// 在像素宠物外面套一层“活着的”小动作：呼吸起伏、轻微摇摆、随机眨眼、
/// 被摸/被喂时向上弹一下再落回。
struct AnimatedPetView: View {

    var species: PetSpecies
    var stage: PetStage
    var mood: PetMood
    var sprite: PetSprite? = nil
    var energy: Double = 0.7
    var size: CGFloat = 240
    /// 每次互动把这个数 +1，宠物就会弹一下
    var reactionTick: Int = 0

    @State private var blinking = false
    @State private var hop: CGFloat = 0
    @State private var squash: CGFloat = 1

    private var asleep: Bool { mood == .sleeping }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: false)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let pace = 0.9 + energy * 0.9
            let breath: CGFloat = asleep
                ? 1 + 0.012 * CGFloat(sin(t * 0.9))
                : 1 + 0.016 * CGFloat(sin(t * pace * 1.5))
            let sway = asleep ? 0.0 : 0.7 * sin(t * 0.5)
            PixelPetView(
                species: species,
                stage: stage,
                mood: mood,
                bob: 0,
                blink: blinking || asleep,
                sprite: sprite,
                energy: energy
            )
            .frame(width: size, height: size)
            .scaleEffect(x: 2 - breath, y: breath)
            .rotationEffect(.degrees(sway))
            .offset(y: hop)
            .scaleEffect(squash)
        }
        .onChange(of: reactionTick) { _, _ in bounce() }
        .task {
            // 随机眨眼：3~7 秒一次，闭眼 0.12 秒
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(Double.random(in: 3.0...7.0) * 1_000_000_000))
                guard !Task.isCancelled, !asleep else { continue }
                blinking = true
                try? await Task.sleep(nanoseconds: 130_000_000)
                blinking = false
            }
        }
    }

    private func bounce() {
        guard !asleep else { return }
        withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) {
            hop = -14
            squash = 0.95
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) {
                hop = 0
                squash = 1
            }
        }
    }
}


