import SwiftUI
import AppKit

struct PresentGameView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var level = 1
    @State private var lives = 3
    @State private var winner = 0
    @State private var picked: Int? = nil
    @State private var pickedAt: TimeInterval = 0
    @State private var decoys: [String] = []

    private let maxLevel = 3
    private var presentCount: Int { level == 3 ? 4 : 3 }
    private var target: String { level == 2 ? "🍬" : "🛷" }
    private var targetName: String { level == 2 ? "the candy cane" : "Santa's sleigh" }
    private var decoyPool: [String] {
        switch level {
        case 1:
            return ["🪨", "🧦", "🍪", "🥛", "🍊", "🔔", "🧸", "🕯️", "🍬"]
        case 2:
            // The sleigh becomes a decoy!
            return ["🛷", "🪨", "🧦", "🍪", "🥛", "🍊", "🔔", "🧸", "🕯️"]
        default:
            // Sleigh is the target again — candy cane joins the decoys
            return ["🍬", "🎅", "🦌", "🪨", "🧦", "🍪", "🥛", "🍊", "🔔", "🧸"]
        }
    }
    private let boxColors: [(box: Color, lid: Color, ribbon: Color)] = [
        (Color(red: 0.72, green: 0.15, blue: 0.18),
         Color(red: 0.85, green: 0.22, blue: 0.25),
         Color(red: 0.92, green: 0.75, blue: 0.35)),
        (Color(red: 0.14, green: 0.40, blue: 0.25),
         Color(red: 0.20, green: 0.50, blue: 0.32),
         Color(red: 0.85, green: 0.28, blue: 0.30)),
        (Color(red: 0.16, green: 0.26, blue: 0.52),
         Color(red: 0.22, green: 0.35, blue: 0.62),
         Color(red: 0.90, green: 0.80, blue: 0.55)),
        (Color(red: 0.45, green: 0.18, blue: 0.45),
         Color(red: 0.55, green: 0.25, blue: 0.55),
         Color(red: 0.92, green: 0.75, blue: 0.35)),
    ]

    private var won: Bool { picked == winner }
    private var gameOver: Bool { lives <= 0 && !won }

    private func reset() {
        winner = Int.random(in: 0..<presentCount)
        picked = nil
        // Distinct decoys for the losing presents
        decoys = Array(decoyPool.shuffled().prefix(presentCount - 1))
    }

    private func fullReset() {
        level = 1
        lives = 3
        reset()
    }

    private func presentCenter(_ i: Int, in size: CGSize) -> CGPoint {
        CGPoint(x: size.width * (Double(i) + 0.5) / Double(presentCount),
                y: size.height * 0.55)
    }

    private func decoyFor(_ i: Int) -> String {
        let losers = (0..<presentCount).filter { $0 != winner }
        return decoys[losers.firstIndex(of: i) ?? 0]
    }

    private func pick(at point: CGPoint, in size: CGSize) {
        guard picked == nil else { return }
        for i in 0..<presentCount {
            let c = presentCenter(i, in: size)
            if abs(point.x - c.x) < 70 && abs(point.y - c.y) < 80 {
                picked = i
                pickedAt = Date().timeIntervalSinceReferenceDate
                if i != winner { lives -= 1 }
                return
            }
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.05, blue: 0.15),
                    Color(red: 0.08, green: 0.11, blue: 0.27),
                    Color(red: 0.13, green: 0.15, blue: 0.33),
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                hud
                    .padding(.horizontal, 24)
                    .padding(.top, 18)
                    .padding(.bottom, 10)

                GeometryReader { geo in
                    TimelineView(.animation) { timeline in
                        Canvas { context, size in
                            drawScene(context: context, size: size,
                                      t: timeline.date.timeIntervalSinceReferenceDate)
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { v in pick(at: v.location, in: geo.size) }
                    )
                }
            }

            if let p = picked {
                if p == winner && level == maxLevel {
                    ZStack {
                        Color.black.opacity(0.55).ignoresSafeArea()
                        WorkshopGreetingView(
                            subtitle: "All three levels cleared!",
                            onPlayAgain: fullReset,
                            onClose: { dismiss() }
                        )
                    }
                } else if p == winner && level < maxLevel {
                    levelUpOverlay
                } else {
                    resultOverlay
                }
            }
        }
        .frame(minWidth: 680, minHeight: 480)
        .onAppear {
            fullReset()
            if CommandLine.arguments.contains("--win-presents") {
                level = maxLevel
                winner = 0
                reset()
                picked = winner
                pickedAt = Date().timeIntervalSinceReferenceDate
            }
        }
    }

    private var hud: some View {
        HStack(spacing: 16) {
            Text("Find the Sleigh")
                .font(.system(size: 19, weight: .bold, design: .serif))
                .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.50))

            Text("Level \(level)/\(maxLevel)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.2))
                )
            Spacer()
            Text(picked == nil
                 ? "One present hides \(targetName) — pick wisely!"
                 : won ? "You found it!" : "Not this time…")
                .font(.system(size: 12, design: .serif))
                .italic()
                .foregroundStyle(.white.opacity(0.55))
            Spacer()

            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < lives ? "heart.fill" : "heart")
                        .foregroundStyle(i < lives ? Color(red: 0.95, green: 0.30, blue: 0.35)
                                                 : .white.opacity(0.25))
                }
            }
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(.white.opacity(0.1), lineWidth: 1)
                )
        )
    }

    private var resultOverlay: some View {
        VStack {
            Spacer()
            HStack(spacing: 16) {
                Text(gameOver
                     ? "❄️ Out of lives — \(targetName) escaped!"
                     : "Just \(decoyFor(picked!)) — better luck next time! \(lives) \(lives == 1 ? "life" : "lives") left")
                    .font(.system(size: 18, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                if gameOver {
                    Button("Play Again") { fullReset() }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.14, green: 0.40, blue: 0.25))
                    Button("Close") { dismiss() }
                        .buttonStyle(.bordered)
                } else {
                    Button("Try Again") { reset() }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.14, green: 0.40, blue: 0.25))
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.08, green: 0.10, blue: 0.24).opacity(0.95))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(gameOver
                                    ? Color(red: 0.85, green: 0.30, blue: 0.35).opacity(0.6)
                                    : .white.opacity(0.2),
                                    lineWidth: 1.5)
                    )
                    .shadow(radius: 20)
            )
            .padding(.bottom, 24)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: picked)
    }

    private var levelUpOverlay: some View {
        VStack {
            Spacer()
            VStack(spacing: 12) {
                Text(level == 1 ? "🛷 → 🍬" : "🍬 → 🛷")
                    .font(.system(size: 40))
                Text("You found \(targetName)!")
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text(level == 1
                     ? "But wait — the candy cane is still missing.\nLevel 2: find it, and beware the sleigh decoy!"
                     : "Santa's sleigh has gone missing — again!\nLevel 3: four presents, one sleigh.")
                    .font(.system(size: 14, design: .serif))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.75))
                Button("Level \(level + 1)") {
                    level += 1
                    reset()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.14, green: 0.40, blue: 0.25))
                .padding(.top, 4)
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(red: 0.08, green: 0.10, blue: 0.24).opacity(0.95))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.5), lineWidth: 1.5)
                    )
                    .shadow(radius: 20)
            )
            .padding(.bottom, 40)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: picked)
    }

    // MARK: - Drawing

    private func drawScene(context: GraphicsContext, size: CGSize, t: TimeInterval) {
        var rng = SeededRNG(seed: 777)

        // Twinkling stars
        for _ in 0..<40 {
            let sx = rng.next() * size.width
            let sy = rng.next() * size.height * 0.6
            let tw = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * 1.8 + rng.next() * .pi * 2))
            let r = 0.8 + rng.next() * 1.2
            context.fill(
                Ellipse().path(in: CGRect(x: sx, y: sy, width: r * 2, height: r * 2)),
                with: .color(.white.opacity(0.25 + 0.55 * tw))
            )
        }

        // Moon
        let moon = CGPoint(x: size.width - 70, y: 55)
        context.fill(
            Ellipse().path(in: CGRect(x: moon.x - 30, y: moon.y - 30, width: 60, height: 60)),
            with: .color(.white.opacity(0.08))
        )
        context.fill(
            Ellipse().path(in: CGRect(x: moon.x - 17, y: moon.y - 17, width: 34, height: 34)),
            with: .color(Color(red: 0.96, green: 0.93, blue: 0.82))
        )

        // Snow ground
        context.fill(
            Ellipse().path(in: CGRect(x: -80, y: size.height - 60,
                                      width: size.width + 160, height: 110)),
            with: .color(Color(red: 0.85, green: 0.90, blue: 1.0).opacity(0.18))
        )
        context.fill(
            Ellipse().path(in: CGRect(x: -120, y: size.height - 36,
                                      width: size.width + 240, height: 80)),
            with: .color(Color(red: 0.90, green: 0.93, blue: 1.0).opacity(0.20))
        )

        // Presents, gently bobbing
        for i in 0..<presentCount {
            var c = presentCenter(i, in: size)
            c.y += sin(t * 1.6 + Double(i) * 2.1) * 6
            let revealed = picked != nil
            drawPresent(context, at: c, palette: boxColors[i], open: revealed)

            // Revealed contents pop up out of the box
            if revealed {
                let prog = min(1, (t - pickedAt) / 0.5)
                let ease = 1 - pow(1 - prog, 3)
                let emoji = i == winner ? target : decoyFor(i)
                let glyph = context.resolve(Text(emoji).font(.system(size: 30 + ease * 30)))
                var fx = context
                fx.opacity = ease
                fx.draw(glyph, at: CGPoint(x: c.x, y: c.y - 45 - ease * 45))
            }
        }

        // Sparkle ring on the winning present once revealed
        if let p = picked, p == winner {
            let prog = min(1, (t - pickedAt) / 0.8)
            let c = presentCenter(p, in: size)
            for k in 0..<10 {
                let ang = Double(k) * .pi * 2 / 10 + t * 0.4
                let d = 70 + prog * 20
                let r = 3 * (1 - prog * 0.5)
                context.fill(
                    Ellipse().path(in: CGRect(x: c.x + cos(ang) * d - r,
                                              y: c.y + sin(ang) * d * 0.6 - r,
                                              width: r * 2, height: r * 2)),
                    with: .color(Color(red: 0.98, green: 0.85, blue: 0.52)
                        .opacity((1 - prog) * 0.9))
                )
            }
        }
    }

    private func drawPresent(_ ctx: GraphicsContext, at c: CGPoint,
                             palette: (box: Color, lid: Color, ribbon: Color), open: Bool) {
        var g = ctx
        g.translateBy(x: c.x, y: c.y)

        // Shadow
        g.fill(Ellipse().path(in: CGRect(x: -48, y: 44, width: 96, height: 14)),
               with: .color(.black.opacity(0.3)))

        // Box
        g.fill(RoundedRectangle(cornerRadius: 8)
                .path(in: CGRect(x: -42, y: -10, width: 84, height: 56)),
               with: .color(palette.box))
        // Ribbon (vertical + horizontal)
        g.fill(Rectangle().path(in: CGRect(x: -8, y: -10, width: 16, height: 56)),
               with: .color(palette.ribbon))

        // Lid — slides up when opened
        let lidY = open ? -26 : -22
        g.fill(RoundedRectangle(cornerRadius: 6)
                .path(in: CGRect(x: -48, y: lidY, width: 96, height: 18)),
               with: .color(palette.lid))
        g.fill(Rectangle().path(in: CGRect(x: -8, y: lidY, width: 16, height: 18)),
               with: .color(palette.ribbon))

        // Bow: two loops + knot (sits on the lid)
        let bowY = lidY - 8
        g.fill(Ellipse().path(in: CGRect(x: -22, y: bowY - 8, width: 18, height: 14)),
               with: .color(palette.ribbon))
        g.fill(Ellipse().path(in: CGRect(x: 4, y: bowY - 8, width: 18, height: 14)),
               with: .color(palette.ribbon))
        g.fill(Ellipse().path(in: CGRect(x: -5, y: bowY - 3, width: 10, height: 9)),
               with: .color(palette.ribbon.opacity(0.85)))
    }
}
