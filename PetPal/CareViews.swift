import SwiftUI

// MARK: - 成长进度卡

struct GrowthCard: View {

    let pet: PetState

    private var stageIndex: Int {
        PetStage.allCases.firstIndex(of: pet.stage) ?? 0
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                Text("成长进度")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)

                Text(pet.stage.title)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.28, green: 0.17, blue: 0.10))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(speciesTagColor, in: Capsule())

                Spacer(minLength: 0)

                Text(String(format: "%.0f%%", pet.stageProgress * 100))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))
                        .frame(height: 9)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.55, green: 0.85, blue: 0.62),
                                         Color(red: 0.98, green: 0.80, blue: 0.42)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(9, geo.size.width * pet.stageProgress), height: 9)

                    HStack(spacing: 0) {
                        ForEach(1..<5, id: \.self) { i in
                            Spacer(minLength: 0)
                            Rectangle()
                                .fill(Color.black.opacity(0.25))
                                .frame(width: 1, height: 9)
                        }
                    }
                    .frame(width: geo.size.width)
                }
            }
            .frame(height: 9)

            HStack(spacing: 6) {
                Text(pet.stageProgressText)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)

                Spacer(minLength: 0)

                chip("陪伴 \(pet.companionDays) 天", tint: Palette.mood)
                chip("步数 +\(String(format: "%.1f", pet.stepBonusDays))", tint: Palette.clean)
                if pet.growthBoost > 0.01 {
                    chip("天气 +\(String(format: "%.1f", pet.growthBoost))", tint: Palette.hunger)
                }
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .glassCard(radius: 20)
    }

    private var speciesTagColor: Color {
        pet.species.patchColor
    }

    private func chip(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold, design: .rounded))
            .foregroundColor(tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 2.5)
            .background(tint.opacity(0.14), in: Capsule())
    }
}

// MARK: - 食物商店

struct FoodShopView: View {

    @ObservedObject private var store = PetStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        coinHeader
                        stepTip

                        ForEach(FoodItem.all) { item in
                            foodRow(item)
                        }

                        Text("积分来自每天走路：每 250 步 = 1 分。今天已走 \(store.stepsToday) 步。")
                            .font(.system(size: 10.5, weight: .medium, design: .rounded))
                            .foregroundColor(Palette.sub)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("食物商店")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundColor(Palette.text)
                }
            }
        }
    }

    private var coinHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "circle.hexagongrid.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Color(red: 0.98, green: 0.78, blue: 0.35))

            VStack(alignment: .leading, spacing: 1) {
                Text("\(store.pet.coins) 积分")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)
                Text("库存 \(store.pet.foodCount) 份食物")
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)
            }

            Spacer(minLength: 0)

            Button {
                store.refreshSteps()
                Haptics.tap()
            } label: {
                Text("结算步数")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(13)
        .glassCard(radius: 18)
    }

    private var stepTip: some View {
        HStack(spacing: 8) {
            Image(systemName: "figure.walk.motion")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Palette.clean)
            Text("不喂食会饿到掉体质，最后会离开。饿了就带它走走换积分。")
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .foregroundColor(Palette.sub)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func foodRow(_ item: FoodItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Palette.hunger.opacity(0.16))
                    .frame(width: 42, height: 42)
                Image(systemName: item.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Palette.hunger)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.text)
                    if store.pet.stock(of: item.id) > 0 {
                        Text("×\(store.pet.stock(of: item.id))")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.clean)
                    }
                }
                Text("饱食 +\(Int(item.hunger * 100))%　心情 +\(Int(item.happiness * 100))%")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)
            }

            Spacer(minLength: 0)

            Button {
                store.buy(item)
            } label: {
                HStack(spacing: 3) {
                    Text("\(item.price)")
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    Image(systemName: "circle.hexagongrid.fill")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundColor(store.pet.coins >= item.price ? Palette.text : Palette.sub)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(
                    (store.pet.coins >= item.price ? Palette.hunger.opacity(0.9) : Color.white.opacity(0.08)),
                    in: Capsule()
                )
            }
            .buttonStyle(.plain)
            .disabled(store.pet.coins < item.price)
        }
        .padding(11)
        .glassCard(radius: 16)
    }
}

// MARK: - 喂食面板

struct FeedSheetView: View {

    @ObservedObject private var store = PetStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showShop = false

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.bg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        Text(store.pet.foodCount > 0 ? "挑一份给它吃" : "家里没食物了")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(Palette.sub)
                            .padding(.top, 6)

                        if store.pet.foodCount == 0 {
                            emptyState
                        } else {
                            ForEach(FoodItem.all.filter { store.pet.stock(of: $0.id) > 0 }) { item in
                                Button {
                                    store.feed(item)
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: item.icon)
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundColor(Palette.hunger)
                                            .frame(width: 34)

                                        Text(item.name)
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundColor(Palette.text)

                                        Text("×\(store.pet.stock(of: item.id))")
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundColor(Palette.clean)

                                        Spacer(minLength: 0)

                                        Text("+\(Int(item.hunger * 100))% 饱食")
                                            .font(.system(size: 10, weight: .medium, design: .rounded))
                                            .foregroundColor(Palette.sub)
                                    }
                                    .padding(13)
                                    .glassCard(radius: 15)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Button {
                            showShop = true
                        } label: {
                            Label("去商店换食物", systemImage: "cart.fill")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Palette.hunger.opacity(0.85), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                        .buttonStyle(PressableButtonStyle())
                        .padding(.top, 2)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("喂食")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(Palette.text)
                }
            }
            .sheet(isPresented: $showShop) { FoodShopView() }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "takeoutbag.and.cup.and.straw")
                .font(.system(size: 30, weight: .light))
                .foregroundColor(Palette.sub)
            Text("用步数积分换点吃的吧")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(Palette.sub)
        }
        .padding(.vertical, 26)
    }
}

// MARK: - 洗澡（拖动花洒）

struct BathView: View {

    @ObservedObject private var store = PetStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var shower: CGPoint = .zero
    @State private var dragging = false
    @State private var finished = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.10, green: 0.14, blue: 0.18),
                             Color(red: 0.16, green: 0.22, blue: 0.27)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 14) {
                    header

                    ZStack {
                        // 宠物
                        PixelPetView(
                            species: store.pet.species,
                            stage: store.pet.stage,
                            mood: .content,
                            bob: 0,
                            blink: false,
                            sprite: store.pet.customSprite,
                            energy: store.pet.energy
                        )
                        .frame(width: 220, height: 220)
                        .overlay { dirtOverlay }
                        .scaleEffect(dragging ? 0.985 : 1)

                        // 花洒
                        showerHead
                            .position(shower == .zero ? CGPoint(x: geo.size.width - 62, y: 175) : shower)
                            .gesture(
                                DragGesture(coordinateSpace: .local)
                                    .onChanged { value in
                                        dragging = true
                                        shower = value.location
                                        if overPet(value.location, in: geo.size) {
                                            store.scrub(0.007)
                                        }
                                    }
                                    .onEnded { _ in
                                        dragging = false
                                    }
                            )
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 300)

                    progressBar
                    footer
                }
                .padding(.horizontal, 18)
            }
        }
        .onAppear {
            if store.pet.bathProgress == 0 { store.scrub(0) }
        }
        .onChange(of: store.pet.bathProgress) { _, new in
            if new == 0 && store.pet.hygiene > 0.95 { finished = true }
        }
    }

    private var header: some View {
        VStack(spacing: 3) {
            Text("给它洗澡")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("按住花洒在它身上来回拖动")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(.top, 8)
    }

    private var showerHead: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 62, height: 62)
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))

            VStack(spacing: 3) {
                Image(systemName: "shower.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(Color(red: 0.62, green: 0.85, blue: 0.95))
                Text("拖我")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .shadow(color: Color(red: 0.5, green: 0.85, blue: 1).opacity(dragging ? 0.5 : 0.15), radius: 16)
    }

    private var dirtOverlay: some View {
        Canvas { ctx, size in
            let level = max(0.0, min(1.0, store.pet.dirtLevel)) * (1 - store.pet.bathProgress)
            guard level > 0.02 else { return }
            let spots: [(Double, Double, Double)] = [
                (0.32, 0.42, 0.09), (0.62, 0.36, 0.07), (0.48, 0.62, 0.11),
                (0.70, 0.58, 0.06), (0.38, 0.70, 0.07), (0.55, 0.50, 0.05)
            ]
            for spot in spots {
                let rect = CGRect(
                    x: size.width * spot.0 - size.width * spot.2 / 2,
                    y: size.height * spot.1 - size.width * spot.2 / 2,
                    width: size.width * spot.2,
                    height: size.width * spot.2
                )
                ctx.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color(red: 0.42, green: 0.31, blue: 0.20).opacity(level * 0.75))
                )
            }
        }
        .blendMode(.multiply)
        .allowsHitTesting(false)
    }

    private var progressBar: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12)).frame(height: 8)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.55, green: 0.86, blue: 0.98), Color(red: 0.36, green: 0.66, blue: 0.95)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * store.pet.bathProgress), height: 8)
                }
            }
            .frame(height: 8)

            Text(finished ? "洗好啦，香香的" : "清洁进度 \(Int(store.pet.bathProgress * 100))%")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.75))
        }
    }

    private var footer: some View {
        Button {
            dismiss()
        } label: {
            Text(finished ? "完成" : "先洗到这")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.10, green: 0.14, blue: 0.18))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(red: 0.70, green: 0.90, blue: 0.98), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.bottom, 10)
    }

    private func overPet(_ point: CGPoint, in size: CGSize) -> Bool {
        let petCenter = CGPoint(x: size.width / 2, y: 175)
        let dx = point.x - petCenter.x
        let dy = point.y - petCenter.y
        return (dx * dx + dy * dy) < 130 * 130
    }
}

// MARK: - 猫砂

struct LitterView: View {

    @ObservedObject private var store = PetStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var scoops = 0

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.bg.ignoresSafeArea()

                VStack(spacing: 16) {
                    Text("猫砂脏度 \(Int(store.pet.litterDirty * 100))%")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.text)

                    litterBox
                        .frame(height: 190)
                        .padding(.horizontal, 24)

                    Text(store.pet.litterDirty > 0.7
                         ? "太脏了，它会不开心、掉心情"
                         : "还比较干净，保持每天铲一次")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.sub)

                    Button {
                        store.scoopLitter()
                        scoops += 1
                        dismiss()
                    } label: {
                        Label("铲干净", systemImage: "hand.raised.fill")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 0.12, green: 0.08, blue: 0.05))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Palette.clean.opacity(0.9), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }
                    .buttonStyle(PressableButtonStyle())
                    .padding(.horizontal, 24)

                    Spacer(minLength: 0)
                }
                .padding(.top, 20)
            }
            .navigationTitle("猫砂盆")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(Palette.text)
                }
            }
        }
    }

    private var litterBox: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(red: 0.88, green: 0.85, blue: 0.78))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.black.opacity(0.12), lineWidth: 1)
                )

            Canvas { ctx, size in
                let dirty = store.pet.litterDirty
                let count = Int(4 + dirty * 16)
                var seed: UInt64 = 88172645463325252
                for i in 0..<count {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let rx = Double(seed % 1000) / 1000
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let ry = Double(seed % 1000) / 1000
                    let w = 8 + Double(i % 5) * 2
                    let rect = CGRect(x: size.width * (0.06 + rx * 0.82),
                                      y: size.height * (0.10 + ry * 0.78),
                                      width: w, height: w * 0.8)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 3),
                             with: .color(Color(red: 0.45, green: 0.33, blue: 0.22).opacity(0.30 + dirty * 0.5)))
                }
            }
            .padding(10)

            Text(dirtyEmoji)
                .font(.system(size: 26))
                .opacity(store.pet.litterDirty > 0.5 ? 1 : 0.35)
        }
    }

    private var dirtyEmoji: String {
        store.pet.litterDirty > 0.75 ? "💩💩" : (store.pet.litterDirty > 0.4 ? "💩" : "✨")
    }
}

// MARK: - 抚摸爱心

struct StrokeHeartsView: View {

    @ObservedObject private var store = PetStore.shared

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let point = store.strokePoint {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: "heart.fill")
                            .font(.system(size: CGFloat(10 + i * 4), weight: .bold))
                            .foregroundColor(Color(red: 0.96, green: 0.46, blue: 0.52).opacity(0.85))
                            .position(
                                x: point.x * geo.size.width + CGFloat((i - 1) * 16),
                                y: (1 - point.y) * geo.size.height - CGFloat(i * 10)
                            )
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .id(store.strokeTick)
            .animation(.easeOut(duration: 0.5), value: store.strokeTick)
        }
        .allowsHitTesting(false)
    }
}
