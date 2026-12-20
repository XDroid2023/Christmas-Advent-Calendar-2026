import SwiftUI

/// Shown when the final level of a mini-game is cleared:
/// "Merry Christmas from Santa and the Elves in the workshop in the North Pole."
struct WorkshopGreetingView: View {
    let subtitle: String
    let onPlayAgain: () -> Void
    let onClose: () -> Void

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            VStack(spacing: 14) {
                // Santa flanked by elves, all gently bobbing
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(0..<5, id: \.self) { i in
                        let isSanta = i == 2
                        Text(isSanta ? "🎅" : "🧝")
                            .font(.system(size: isSanta ? 64 : 40))
                            .offset(y: sin(t * 2.2 + Double(i) * 1.1) * (isSanta ? 3 : 5))
                    }
                }

                Text("Merry Christmas!")
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(
                        LinearGradient(colors: [
                            Color(red: 0.98, green: 0.85, blue: 0.52),
                            Color(red: 0.82, green: 0.56, blue: 0.22),
                        ], startPoint: .top, endPoint: .bottom)
                    )
                Text("from Santa and the Elves\nin the workshop at the North Pole")
                    .font(.system(size: 15, design: .serif))
                    .italic()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.8))
                Text(subtitle)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(red: 0.98, green: 0.87, blue: 0.60))
                HStack(spacing: 16) {
                    Button("Play Again", action: onPlayAgain)
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.14, green: 0.40, blue: 0.25))
                    Button("Close", action: onClose)
                        .buttonStyle(.bordered)
                }
                .padding(.top, 4)
            }
            .padding(36)
            .background(
                ZStack {
                    // Warm workshop glow behind the panel
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(red: 0.10, green: 0.09, blue: 0.18).opacity(0.97))
                    // Fireplace glow at the bottom of the card
                    VStack {
                        Spacer()
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        .clear,
                                        Color(red: 0.9, green: 0.45, blue: 0.15).opacity(0.15),
                                    ],
                                    startPoint: .top, endPoint: .bottom
                                )
                            )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.5), lineWidth: 1.5)
                )
                .shadow(radius: 30)
            )
        }
    }
}
