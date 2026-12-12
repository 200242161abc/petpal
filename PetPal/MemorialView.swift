import SwiftUI

/// 离世纪念页
struct MemorialView: View {

    @ObservedObject private var store = PetStore.shared
    let pet: PetState

    init(pet: PetState) {
        self.pet = pet
    }

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            RadialGradient(
                colors: [Color.white.opacity(0.06), .clear],
                center: .center,
                startRadius: 10,
                endRadius: 320
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()

                PixelPetView(
                    species: pet.species,
                    stage: pet.stage,
                    mood: .sleeping,
                    bob: 0,
                    blink: false,
                    sprite: pet.customSprite
                )
                .frame(width: 190, height: 190)
                .saturation(0.15)
                .opacity(0.72)

                VStack(spacing: 8) {
                    Text("\(pet.name) 走了")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.text)

                    Text(pet.deathCause ?? "安静地睡着了")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.sub)

                    Text("陪伴了 \(pet.companionDays) 天 · 第 \(pet.generation) 代 · \(pet.careCount) 次照顾")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(Palette.sub.opacity(0.8))
                }
                .multilineTextAlignment(.center)

                Spacer()

                Button {
                    store.farewell()
                } label: {
                    Text("送别，领养新的伙伴")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 0.12, green: 0.08, blue: 0.05))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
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
                .padding(.horizontal, 26)
                .padding(.bottom, 26)
            }
        }
    }
}
