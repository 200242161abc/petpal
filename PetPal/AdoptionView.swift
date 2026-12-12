import SwiftUI

/// 领养流程：选种类 / 选自己画的像素宠物 / 起名 / 开始陪伴
struct AdoptionView: View {

    @ObservedObject private var store = PetStore.shared
    @ObservedObject private var library = CustomPetLibrary.shared

    @State private var species: PetSpecies = .cat
    @State private var sprite: PetSprite?
    @State private var name: String = "团子"
    @State private var showEditor = false
    @State private var bob: CGFloat = 0

    private let namePool = ["团子", "豆豆", "芝麻", "奶糖", "年糕", "花卷", "布丁"]

    init() {}

    var body: some View {
        ZStack {
            background

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Text("领养一只伙伴")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.text)
                        Text("收养后会按真实时间长大，好好照顾它")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(Palette.sub)
                    }
                    .padding(.top, 22)

                    PixelPetView(
                        species: species,
                        stage: .baby,
                        mood: .content,
                        bob: bob,
                        blink: false,
                        sprite: sprite
                    )
                    .frame(width: 200, height: 200)

                    speciesRow
                    nameField
                    adoptButton

                    Text("提示：每天的步数会转化成成长值，走得越多长得越快")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.sub.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                bob = 1
            }
        }
        .sheet(isPresented: $showEditor) {
            PetEditorView()
        }
        .onChange(of: showEditor) { _, editing in
            // 在工坊里画好并「保存并使用」后，把结果带回领养页
            guard !editing, let drawn = store.pet.customSprite, !drawn.isEmpty else { return }
            sprite = drawn
            name = store.pet.name
        }
    }

    private var background: some View {
        ZStack {
            Palette.bg
            RadialGradient(
                colors: [Palette.hunger.opacity(0.18), .clear],
                center: UnitPoint(x: 0.5, y: 0.25),
                startRadius: 10,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }

    private var speciesRow: some View {
        HStack(spacing: 10) {
            speciesCard(.cat, title: "小猫", icon: "pawprint.fill")
            speciesCard(.dog, title: "小狗", icon: "pawprint.fill")

            Button {
                showEditor = true
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "paintbrush.pointed.fill")
                        .font(.system(size: 17, weight: .semibold))
                    Text("自己画")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(sprite == nil ? Color.white.opacity(0.06) : Palette.mood.opacity(0.22))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(sprite == nil ? Palette.stroke : Palette.mood.opacity(0.6), lineWidth: 1)
                )
                .foregroundColor(sprite == nil ? Palette.sub : Palette.mood)
            }
            .buttonStyle(.plain)
        }
    }

    private func speciesCard(_ value: PetSpecies, title: String, icon: String) -> some View {
        let selected = sprite == nil && species == value
        return Button {
            species = value
            sprite = nil
            if namePool.contains(name) || name.isEmpty {
                name = value.defaultName
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(selected ? Palette.hunger.opacity(0.22) : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(selected ? Palette.hunger.opacity(0.6) : Palette.stroke, lineWidth: 1)
            )
            .foregroundColor(selected ? Palette.hunger : Palette.sub)
        }
        .buttonStyle(.plain)
    }

    private var nameField: some View {
        HStack(spacing: 10) {
            Image(systemName: "textformat")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Palette.sub)

            TextField("给它起个名字", text: $name)
                .textFieldStyle(.plain)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.text)
                .submitLabel(.done)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .glassCard(radius: 16)
    }

    private var adoptButton: some View {
        Button {
            store.adopt(species: species, name: name, sprite: sprite)
        } label: {
            Text("带它回家")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.12, green: 0.08, blue: 0.05))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [Palette.hunger, Color(red: 0.95, green: 0.78, blue: 0.45)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }
}
