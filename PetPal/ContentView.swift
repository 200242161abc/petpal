import SwiftUI

struct ContentView: View {

    @ObservedObject private var store = PetStore.shared
    @ObservedObject private var weather = WeatherService.shared
    @ObservedObject private var steps = StepService.shared
    @Environment(\.scenePhase) private var scenePhase

    @State private var bob: CGFloat = 0
    @State private var blink = false
    @State private var showRename = false
    @State private var showEditor = false
    @State private var showFamily = false
    @State private var draftName = ""
    @State private var liveActive = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init() {}

    var body: some View {
        GeometryReader { geo in
            let petSide = min(280, max(160, geo.size.height * 0.30))

            ZStack {
                background

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 9) {
                        header
                        petArea(side: petSide)
                        infoCard
                        statsCard
                        actionRow
                        if store.pet.isSick {
                            treatButton
                        }
                        livePill
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 16)
                }
            }
            .overlay {
                if !store.pet.isAlive && !store.adoptionNeeded {
                    MemorialView(pet: store.pet)
                }
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { store.adoptionNeeded },
            set: { _ in }
        )) {
            AdoptionView()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                bob = 1
            }
            if !store.adoptionNeeded {
                weather.refresh()
                LiveActivityManager.shared.startIfNeeded()
                PetNotifier.shared.requestPermission()
            }
            liveActive = LiveActivityManager.shared.userEnabled
        }
        .onReceive(ticker) { _ in
            store.tick()
            randomBlink()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.tick()
                store.refreshSteps()
                LiveActivityManager.shared.startIfNeeded()
                if Date().timeIntervalSince(weather.snapshot?.updatedAt ?? .distantPast) > 600 {
                    weather.refresh()
                }
            } else {
                store.saveNow()
            }
        }
        .alert("给它起个名字", isPresented: $showRename) {
            TextField("名字", text: $draftName)
            Button("取消", role: .cancel) { }
            Button("确定") { store.rename(draftName) }
        }
        .sheet(isPresented: $showEditor) {
            PetEditorView()
        }
        .sheet(isPresented: $showFamily) {
            FamilyView()
        }
    }

    // MARK: 背景

    private var background: some View {
        ZStack {
            Palette.bg

            RadialGradient(
                colors: [store.pet.species.patchColor.opacity(0.22), .clear],
                center: UnitPoint(x: 0.5, y: 0.28),
                startRadius: 10,
                endRadius: 380
            )

            RadialGradient(
                colors: [Palette.energy.opacity(0.10), .clear],
                center: UnitPoint(x: 0.85, y: 0.88),
                startRadius: 10,
                endRadius: 300
            )
        }
        .ignoresSafeArea()
    }

    // MARK: 顶部

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Button {
                draftName = store.pet.name
                showRename = true
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(store.pet.name)
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.text)
                        Image(systemName: "pencil")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Palette.sub)
                    }
                    Text("\(store.pet.lookTitle) · \(store.pet.stage.title) · 陪伴第 \(store.pet.companionDays) 天 · 第 \(store.pet.generation) 代")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.sub)
                        .lineLimit(1)
                }
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            iconButton("heart.circle.fill") { showFamily = true }
            iconButton("square.grid.3x3.fill") { showEditor = true }
            menuButton
        }
        .padding(.vertical, 4)
    }

    private func iconButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Palette.text)
                .frame(width: 32, height: 32)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var menuButton: some View {
        Menu {
            ForEach(PetSpecies.allCases, id: \.self) { species in
                Button {
                    store.useBuiltIn(species)
                } label: {
                    Label(species.title, systemImage: species == store.pet.species ? "checkmark" : "pawprint.fill")
                }
            }
            Divider()
            Button { showEditor = true } label: {
                Label("自己做一只像素宠物", systemImage: "paintbrush.pointed.fill")
            }
            Button { showFamily = true } label: {
                Label("家庭与繁育", systemImage: "heart.circle.fill")
            }
            Button { toggleLive() } label: {
                Label(liveActive ? "关闭灵动岛常驻" : "在灵动岛常驻", systemImage: "bolt.horizontal.fill")
            }
            Divider()
            Button {
                store.fastForwardDay()
            } label: {
                Label("快进一天（调试）", systemImage: "forward.fill")
            }
            Button(role: .destructive) {
                store.beginAdoption()
            } label: {
                Label("重新领养", systemImage: "arrow.counterclockwise")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(Palette.text)
                .frame(width: 32, height: 32)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
        }
    }

    // MARK: 宠物

    private func petArea(side: CGFloat) -> some View {
        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.45))
                .frame(width: side * 0.5, height: 18)
                .blur(radius: 9)
                .offset(y: side * 0.36)

            PixelPetView(
                species: store.pet.species,
                stage: store.pet.stage,
                mood: store.pet.mood,
                bob: bob,
                blink: blink,
                sprite: store.pet.customSprite
            )
            .frame(width: side, height: side)

            if store.pet.isSleeping {
                sleepZ(side: side)
            }

            if let feedback = store.feedback {
                feedbackBubble(feedback.text, side: side)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: side)
        .contentShape(Rectangle())
        .onTapGesture {
            store.pat()
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.72), value: store.feedback)
    }

    private func sleepZ(side: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("z").font(.system(size: 12, weight: .bold, design: .rounded))
            Text("Z").font(.system(size: 18, weight: .bold, design: .rounded))
        }
        .foregroundColor(Palette.text.opacity(0.6))
        .offset(x: side * 0.30, y: -side * 0.30)
    }

    private func feedbackBubble(_ text: String, side: CGFloat) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(Palette.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
            .offset(y: -side * 0.40)
            .transition(.scale(scale: 0.85).combined(with: .opacity))
    }

    // MARK: 天气 + 步数

    private var infoCard: some View {
        VStack(spacing: 9) {
            Button {
                weather.refresh()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: weather.snapshot?.symbol ?? "cloud.sun.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Palette.hunger)
                        .frame(width: 24)

                    Text(weather.snapshot?.temperatureText ?? "--°")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.text)

                    Text(weather.snapshot?.text ?? weather.statusText)
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.sub)
                        .lineLimit(1)

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Palette.sub)
                }
            }
            .buttonStyle(.plain)

            Divider().overlay(Color.white.opacity(0.08))

            HStack(spacing: 10) {
                Image(systemName: "figure.walk")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Palette.clean)
                    .frame(width: 24)

                Text("\(store.stepsToday) 步")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.text)

                Text(steps.isAvailable ? steps.statusText : "本机不支持计步")
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundColor(Palette.sub)
                    .lineLimit(1)

                Spacer(minLength: 0)

                Text("成长 +\(String(format: "%.1f", store.pet.stepBonusDays)) 天")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.clean)
            }

            Text(store.moodLine(weather: weather.snapshot))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(Palette.sub.opacity(0.85))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .glassCard(radius: 20)
    }

    // MARK: 数值

    private var statsCard: some View {
        VStack(spacing: 8) {
            StatBar(icon: "fork.knife", title: "饱食", value: store.pet.hunger, tint: Palette.hunger)
            StatBar(icon: "heart.fill", title: "心情", value: store.pet.happiness, tint: Palette.mood)
            StatBar(icon: "bolt.fill", title: "精力", value: store.pet.energy, tint: Palette.energy)
            StatBar(icon: "drop.fill", title: "清洁", value: store.pet.hygiene, tint: Palette.clean)
            StatBar(
                icon: "cross.case.fill",
                title: "体质",
                value: store.pet.vitality,
                tint: Color(red: 0.56, green: 0.82, blue: 0.55)
            )
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .glassCard(radius: 20)
    }

    // MARK: 操作

    private var actionRow: some View {
        HStack(spacing: 8) {
            ActionButton(icon: "fork.knife", title: "喂食", tint: Palette.hunger) {
                store.feed()
            }
            ActionButton(icon: "gamecontroller.fill", title: "玩耍", tint: Palette.mood) {
                store.play()
            }
            ActionButton(
                icon: store.pet.isSleeping ? "sun.max.fill" : "moon.fill",
                title: store.pet.isSleeping ? "叫醒" : "睡觉",
                tint: Palette.energy
            ) {
                store.toggleSleep()
            }
            ActionButton(icon: "drop.fill", title: "清洁", tint: Palette.clean) {
                store.clean()
            }
        }
    }

    private var treatButton: some View {
        Button {
            store.treat()
        } label: {
            Label("带它去看医生", systemImage: "cross.case.fill")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.12, green: 0.08, blue: 0.05))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.98, green: 0.62, blue: 0.55), Palette.hunger],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }

    private var livePill: some View {
        Button {
            toggleLive()
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(liveActive ? Color.green : Palette.sub)
                    .frame(width: 6, height: 6)
                Text(liveActive ? "灵动岛常驻中 · 可直接喂食" : "在灵动岛显示宠物")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.sub)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: 动作

    private func toggleLive() {
        let next = !liveActive
        if next && !LiveActivityManager.shared.systemAllows {
            liveActive = false
            return
        }
        LiveActivityManager.shared.setEnabled(next)
        liveActive = next
        Haptics.tap()
    }

    private func randomBlink() {
        guard !blink else { return }
        guard Int.random(in: 0..<6) == 0 else { return }
        blink = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            blink = false
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
