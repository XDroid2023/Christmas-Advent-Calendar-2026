import SwiftUI
import AppKit

struct SnowballGameView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechManager()

    @State private var level = 1
    @State private var lives = 5
    @State private var levelHits = 0
    @State private var levelTransition = false
    @State private var elfEpoch: [TimeInterval] = [0, 0, 0, 0]
    @State private var snowballs: [(from: CGPoint, to: CGPoint, t0: TimeInterval)] = []
    @State private var bursts: [(point: CGPoint, t0: TimeInterval, isHit: Bool)] = []
    @State private var taunts: [(elf: Int, t0: TimeInterval)] = []
    @State private var lastThrow: (point: CGPoint, t0: TimeInterval)?
    @State private var cursor: CGPoint? = nil

    private let maxLevel = 2
    private let maxHits = 10       // per level
    private let maxScore = 25      // per level

    private var elfCount: Int { level == 1 ? 3 : 4 }
    private var hitRadius: Double { level == 1 ? 42 : 36 }
    private var gameOver: Bool { lives <= 0 }
    private var won: Bool { levelHits >= maxHits && level == maxLevel }
    private var score: Int { (level - 1) * maxScore + levelHits * maxScore / maxHits }

    // MARK: - Game logic

    private func elfInfo(_ i: Int, now t: TimeInterval, in size: CGSize) -> (pos: CGPoint, right: Bool) {
        let elapsed = max(0, t - elfEpoch[i])
        // Elves speed up as your hit count climbs — and level 2 is faster still
        let speedFactor = level == 1 ? 1.0 : 0.7
        let period = max(1.6, (4.6 + Double(i) * 1.4 - Double(levelHits) * 0.12) * speedFactor)
        let phase = elapsed.truncatingRemainder(dividingBy: period * 2)
        let span = max(1, size.width - 100)
        let u = phase < period ? phase / period : (period * 2 - phase) / period
        let x = 50 + u * span

        let rows: [Double] = level == 1
            ? [120, 215, 305, 0]
            : [100, 178, 256, 330]
        // Level 2 elves bounce harder and more erratically
        let bobAmp = level == 1 ? 10.0 : 20.0
        let bobFreq = level == 1 ? 3.1 : 4.4
        let y = rows[i] + sin(elapsed * bobFreq + Double(i) * 2.1) * bobAmp
        return (CGPoint(x: x, y: min(y, size.height - 85)), phase < period)
    }

    private func throwSnowball(at point: CGPoint, in size: CGSize) {
        guard !gameOver && !won && !levelTransition else { return }
        let now = Date().timeIntervalSinceReferenceDate
        snowballs.append((CGPoint(x: size.width / 2, y: size.height - 44), point, now))
        lastThrow = (point, now)

        var hit = false
        for i in 0..<elfCount {
            let p = elfInfo(i, now: now, in: size).pos
            if hypot(p.x - point.x, p.y - point.y) < hitRadius {
                hit = true
                levelHits += 1
                elfEpoch[i] = now + Double(i + 1) * 0.53 // reshuffle that elf's phase
                break
            }
        }
        if !hit {
            lives -= 1
            // The nearest elf taunts you: "Ha ha!"
            var nearest = 0
            var nearestD = Double.greatestFiniteMagnitude
            for i in 0..<elfCount {
                let p = elfInfo(i, now: now, in: size).pos
                let d = hypot(p.x - point.x, p.y - point.y)
                if d < nearestD { nearestD = d; nearest = i }
            }
            taunts.append((nearest, now))
            speech.speak("Ha ha!", "")
        }
        bursts.append((point, now, hit))

        if levelHits >= maxHits && level < maxLevel && !gameOver {
            levelTransition = true
        }

        snowballs.removeAll { now - $0.t0 > 1 }
        bursts.removeAll { now - $0.t0 > 1 }
        taunts.removeAll { now - $0.t0 > 2 }
    }

    private func startNextLevel() {
        let now = Date().timeIntervalSinceReferenceDate
        level += 1
        levelHits = 0
        levelTransition = false
        elfEpoch = [now, now + 0.9, now + 1.8, now + 2.7]
        snowballs = []
        bursts = []
    }

    private func reset() {
        let now = Date().timeIntervalSinceReferenceDate
        level = 1
        lives = 5
        levelHits = 0
        levelTransition = false
        elfEpoch = [now, now + 1.3, now + 2.6, now + 3.9]
        snowballs = []
        bursts = []
        taunts = []
        lastThrow = nil
    }

    // MARK: - View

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
                            drawField(context: context, size: size,
                                      t: timeline.date.timeIntervalSinceReferenceDate)
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { v in throwSnowball(at: v.location, in: geo.size) }
                    )
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let p): cursor = p
                        case .ended: cursor = nil
                        }
                    }
                    .onHover { inside in
                        if inside { NSCursor.crosshair.push() } else { NSCursor.pop() }
                    }
                }
            }

            if won {
                ZStack {
                    Color.black.opacity(0.6).ignoresSafeArea()
                    WorkshopGreetingView(
                        subtitle: "Snowball Fight cleared — \(score) points!",
                        onPlayAgain: reset,
                        onClose: { dismiss() }
                    )
                }
            } else if gameOver {
                resultOverlay
            } else if levelTransition {
                levelOverlay
            }
        }
        .frame(minWidth: 720, minHeight: 540)
        .onAppear {
            reset()
            if CommandLine.arguments.contains("--win-game") {
                level = maxLevel
                levelHits = maxHits
            }
            if CommandLine.arguments.contains("--taunt") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    throwSnowball(at: CGPoint(x: 8, y: 8), in: CGSize(width: 720, height: 460))
                }
            }
        }
        .onDisappear { NSCursor.pop(); speech.stop() }
    }

    private var hud: some View {
        HStack(spacing: 16) {
            Text("Snowball Fight!")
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

            Text("Click an elf to throw — misses cost a life!")
                .font(.system(size: 11, design: .serif))
                .italic()
                .foregroundStyle(.white.opacity(0.45))

            Spacer()

            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { i in
                    Image(systemName: i < lives ? "heart.fill" : "heart")
                        .foregroundStyle(i < lives ? Color(red: 0.95, green: 0.30, blue: 0.35)
                                                 : .white.opacity(0.25))
                }
            }

            Text("Hits \(levelHits)/\(maxHits)")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.8))

            Text("Score \(score)/\(maxScore * maxLevel)")
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(red: 0.98, green: 0.87, blue: 0.60))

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

    private var levelOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("⚔️")
                    .font(.system(size: 50))
                Text("Level \(level) cleared!")
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text("Level \(level + 1) — more elves, faster, harder to hit.\nYou keep your \(lives) \(lives == 1 ? "life" : "lives").")
                    .font(.system(size: 15, design: .serif))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.75))
                Button("Bring it on") { startNextLevel() }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.14, green: 0.40, blue: 0.25))
                    .padding(.top, 6)
            }
            .padding(36)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(red: 0.08, green: 0.10, blue: 0.24))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.4), lineWidth: 1.5)
                    )
                    .shadow(radius: 30)
            )
        }
    }

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("❄️")
                    .font(.system(size: 56))
                Text("Snowed under!")
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text("Final score: \(score)/\(maxScore * maxLevel) (reached level \(level))")
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(.white.opacity(0.75))
                HStack(spacing: 16) {
                    Button("Play Again") { reset() }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.14, green: 0.40, blue: 0.25))
                    Button("Close") { dismiss() }
                        .buttonStyle(.bordered)
                }
                .padding(.top, 6)
            }
            .padding(36)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(red: 0.08, green: 0.10, blue: 0.24))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.4), lineWidth: 1.5)
                    )
                    .shadow(radius: 30)
            )
        }
    }

    // MARK: - Drawing

    private func drawField(context: GraphicsContext, size: CGSize, t: TimeInterval) {
        var rng = SeededRNG(seed: 777)

        // Twinkling stars in the upper sky
        for _ in 0..<46 {
            let sx = rng.next() * size.width
            let sy = rng.next() * size.height * 0.55
            let tw = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * 1.8 + rng.next() * .pi * 2))
            let r = 0.8 + rng.next() * 1.2
            context.fill(
                Ellipse().path(in: CGRect(x: sx, y: sy, width: r * 2, height: r * 2)),
                with: .color(.white.opacity(0.25 + 0.55 * tw))
            )
        }

        // Moon with halo, upper right
        let moon = CGPoint(x: size.width - 80, y: 60)
        context.fill(
            Ellipse().path(in: CGRect(x: moon.x - 34, y: moon.y - 34, width: 68, height: 68)),
            with: .color(.white.opacity(0.08))
        )
        context.fill(
            Ellipse().path(in: CGRect(x: moon.x - 20, y: moon.y - 20, width: 40, height: 40)),
            with: .color(Color(red: 0.96, green: 0.93, blue: 0.82))
        )

        // Distant pine tree line behind the snow bank
        var tx: Double = -20
        var treeSeed = SeededRNG(seed: 42)
        while tx < size.width + 40 {
            let th = 40 + treeSeed.next() * 45
            let tw2 = 26 + treeSeed.next() * 18
            var tree = Path()
            tree.move(to: CGPoint(x: tx + tw2 / 2, y: size.height - 50 - th))
            tree.addLine(to: CGPoint(x: tx, y: size.height - 48))
            tree.addLine(to: CGPoint(x: tx + tw2, y: size.height - 48))
            tree.closeSubpath()
            context.fill(tree, with: .color(Color(red: 0.06, green: 0.16, blue: 0.11).opacity(0.9)))
            tx += tw2 + 8
        }

        // Snow ground — two layered drifts
        context.fill(
            Ellipse().path(in: CGRect(x: -80, y: size.height - 58,
                                      width: size.width + 160, height: 110)),
            with: .color(Color(red: 0.85, green: 0.90, blue: 1.0).opacity(0.18))
        )
        context.fill(
            Ellipse().path(in: CGRect(x: -120, y: size.height - 34,
                                      width: size.width + 240, height: 80)),
            with: .color(Color(red: 0.90, green: 0.93, blue: 1.0).opacity(0.20))
        )

        // Elves
        if !gameOver && !won && !levelTransition {
            for i in 0..<elfCount {
                let info = elfInfo(i, now: t, in: size)
                drawElf(context, at: info.pos, facingRight: info.right, level: level)
            }
        }

        // Taunting "Ha ha!" bubbles — the nearest elf mocks every miss
        for ta in taunts {
            let age = t - ta.t0
            guard age < 1.3 else { continue }
            let info = elfInfo(ta.elf, now: t, in: size)
            let fade = age > 1.0 ? (1.3 - age) / 0.3 : 1.0
            let rise = min(1, age / 0.15)

            let label = context.resolve(
                Text("Ha ha!")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.25, green: 0.12, blue: 0.12))
            )
            let m = label.measure(in: CGSize(width: 200, height: 60))
            let bx = info.pos.x
            let by = info.pos.y - 62 - rise * 6
            var fx = context
            fx.opacity = fade
            // Bubble
            fx.fill(
                RoundedRectangle(cornerRadius: 9).path(in: CGRect(
                    x: bx - m.width / 2 - 9, y: by - m.height / 2 - 6,
                    width: m.width + 18, height: m.height + 12)),
                with: .color(.white.opacity(0.95))
            )
            // Tail pointing down at the elf
            var tail = Path()
            tail.move(to: CGPoint(x: bx - 5, y: by + m.height / 2 + 5))
            tail.addLine(to: CGPoint(x: bx + 2, y: by + m.height / 2 + 16))
            tail.addLine(to: CGPoint(x: bx + 8, y: by + m.height / 2 + 5))
            tail.closeSubpath()
            fx.fill(tail, with: .color(.white.opacity(0.95)))
            fx.draw(label, at: CGPoint(x: bx, y: by))
        }

        // The thrower at the bottom, arm tracking the latest throw
        drawThrower(context, at: CGPoint(x: size.width / 2, y: size.height - 20), t: t)

        // Flying snowballs with ghost trails (0.18s flight)
        for sb in snowballs {
            let prog = (t - sb.t0) / 0.18
            guard prog < 1 else { continue }
            for ghost in stride(from: 0.0, through: 0.16, by: 0.08) {
                let p = min(1, max(0, prog - ghost))
                guard p > 0 else { continue }
                let x = sb.from.x + (sb.to.x - sb.from.x) * p
                let y = sb.from.y + (sb.to.y - sb.from.y) * p
                let r = (7.0 - p * 2.0) * (1 - ghost * 2)
                guard r > 0 else { continue }
                context.fill(
                    Ellipse().path(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                    with: .color(.white.opacity(0.95 - ghost * 4))
                )
            }
        }

        // Impact bursts (0.45s)
        for b in bursts {
            let prog = (t - b.t0) / 0.45
            guard prog < 1 else { continue }
            if b.isHit {
                // Starburst spikes
                for k in 0..<8 {
                    let ang = Double(k) * .pi / 4 + 0.3
                    let r0 = 6 + prog * 10
                    let r1 = 14 + prog * 30
                    var line = Path()
                    line.move(to: CGPoint(x: b.point.x + cos(ang) * r0,
                                          y: b.point.y + sin(ang) * r0))
                    line.addLine(to: CGPoint(x: b.point.x + cos(ang) * r1,
                                             y: b.point.y + sin(ang) * r1))
                    context.stroke(line, with: .color(Color(red: 0.85, green: 0.95, blue: 1.0)
                        .opacity(0.9 * (1 - prog))), lineWidth: 2.5)
                }
                let ring = 8 + prog * 30
                context.stroke(
                    Ellipse().path(in: CGRect(x: b.point.x - ring, y: b.point.y - ring,
                                              width: ring * 2, height: ring * 2)),
                    with: .color(Color(red: 0.75, green: 0.90, blue: 1.0).opacity(0.8 * (1 - prog))),
                    lineWidth: 3
                )
            } else {
                // Grey snow puff
                for k in 0..<5 {
                    let ang = Double(k) * .pi * 2 / 5 + 0.6
                    let d = 4 + prog * 20
                    let r = 4 + prog * 5
                    context.fill(
                        Ellipse().path(in: CGRect(x: b.point.x + cos(ang) * d - r,
                                                  y: b.point.y + sin(ang) * d - r,
                                                  width: r * 2, height: r * 2)),
                        with: .color(.white.opacity(0.5 * (1 - prog)))
                    )
                }
            }
        }

        // Icy crosshair at the cursor
        if let c = cursor, !gameOver && !won && !levelTransition {
            let g = 0.6 + 0.4 * sin(t * 4)
            context.stroke(
                Ellipse().path(in: CGRect(x: c.x - 10, y: c.y - 10, width: 20, height: 20)),
                with: .color(Color(red: 0.75, green: 0.90, blue: 1.0).opacity(0.5 + 0.3 * g)),
                lineWidth: 1.5
            )
            for ang in [0.0, .pi / 2, .pi, .pi * 1.5] {
                var tick = Path()
                tick.move(to: CGPoint(x: c.x + cos(ang) * 12, y: c.y + sin(ang) * 12))
                tick.addLine(to: CGPoint(x: c.x + cos(ang) * 17, y: c.y + sin(ang) * 17))
                context.stroke(tick, with: .color(.white.opacity(0.6)), lineWidth: 1.5)
            }
        }
    }

    // MARK: - Elf sprite

    private func drawElf(_ ctx: GraphicsContext, at p: CGPoint, facingRight: Bool, level: Int) {
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        if !facingRight { c.scaleBy(x: -1, y: 1) }

        // Level 2 "night elves" wear plum and steel blue
        let green = level == 1 ? Color(red: 0.16, green: 0.48, blue: 0.30)
                               : Color(red: 0.24, green: 0.30, blue: 0.55)
        let darkGreen = level == 1 ? Color(red: 0.10, green: 0.34, blue: 0.21)
                                   : Color(red: 0.36, green: 0.16, blue: 0.45)
        let skin = Color(red: 0.95, green: 0.78, blue: 0.60)
        let red = level == 1 ? Color(red: 0.80, green: 0.20, blue: 0.22)
                             : Color(red: 0.62, green: 0.20, blue: 0.55)

        // Soft shadow
        c.fill(Ellipse().path(in: CGRect(x: -18, y: 24, width: 36, height: 8)),
               with: .color(.black.opacity(0.25)))

        // Tunic body
        c.fill(RoundedRectangle(cornerRadius: 9)
                .path(in: CGRect(x: -15, y: 0, width: 30, height: 26)),
               with: .color(green))
        // Belt + buckle
        c.fill(Rectangle().path(in: CGRect(x: -15, y: 14, width: 30, height: 5)),
               with: .color(Color(red: 0.15, green: 0.12, blue: 0.12)))
        c.fill(Rectangle().path(in: CGRect(x: -4, y: 13.5, width: 8, height: 6)),
               with: .color(Color(red: 0.92, green: 0.75, blue: 0.30)))
        // Collar
        c.fill(RoundedRectangle(cornerRadius: 3)
                .path(in: CGRect(x: -10, y: -2, width: 20, height: 6)),
               with: .color(red))

        // Ears (pointy, sideways)
        for side in [-1.0, 1.0] {
            var ear = Path()
            ear.move(to: CGPoint(x: 9 * side, y: -13))
            ear.addLine(to: CGPoint(x: 18 * side, y: -17))
            ear.addLine(to: CGPoint(x: 9 * side, y: -9))
            ear.closeSubpath()
            c.fill(ear, with: .color(skin))
        }

        // Head
        c.fill(Ellipse().path(in: CGRect(x: -11, y: -21, width: 22, height: 22)),
               with: .color(skin))
        // Eyes
        c.fill(Ellipse().path(in: CGRect(x: -5.5, y: -13, width: 3, height: 4)),
               with: .color(Color(red: 0.15, green: 0.10, blue: 0.15)))
        c.fill(Ellipse().path(in: CGRect(x: 3.0, y: -13, width: 3, height: 4)),
               with: .color(Color(red: 0.15, green: 0.10, blue: 0.15)))
        // Smile
        var smile = Path()
        smile.move(to: CGPoint(x: -3.5, y: -6.5))
        smile.addQuadCurve(to: CGPoint(x: 3.5, y: -6.5), control: CGPoint(x: 0, y: -4))
        c.stroke(smile, with: .color(Color(red: 0.55, green: 0.30, blue: 0.25)), lineWidth: 1.2)

        // Floppy hat: brim + bent cone + pom-pom
        c.fill(RoundedRectangle(cornerRadius: 3)
                .path(in: CGRect(x: -12.5, y: -25, width: 25, height: 6)),
               with: .color(red))
        var hat = Path()
        hat.move(to: CGPoint(x: -11, y: -25))
        hat.addQuadCurve(to: CGPoint(x: -14, y: -44),
                         control: CGPoint(x: -14, y: -36))
        hat.addQuadCurve(to: CGPoint(x: 11, y: -25),
                         control: CGPoint(x: 8, y: -40))
        hat.closeSubpath()
        c.fill(hat, with: .color(darkGreen))
        c.fill(Ellipse().path(in: CGRect(x: -19, y: -48, width: 9, height: 9)),
               with: .color(.white))
    }

    // MARK: - Thrower sprite

    private func drawThrower(_ ctx: GraphicsContext, at base: CGPoint, t: TimeInterval) {
        var c = ctx
        c.translateBy(x: base.x, y: base.y)

        let coat = Color(red: 0.72, green: 0.16, blue: 0.20)
        let skin = Color(red: 0.95, green: 0.78, blue: 0.60)

        // Shadow
        c.fill(Ellipse().path(in: CGRect(x: -20, y: 14, width: 40, height: 9)),
               with: .color(.black.opacity(0.25)))
        // Coat
        c.fill(RoundedRectangle(cornerRadius: 14)
                .path(in: CGRect(x: -17, y: -26, width: 34, height: 42)),
               with: .color(coat))
        // Coat trim
        c.fill(Rectangle().path(in: CGRect(x: -17, y: 10, width: 34, height: 5)),
               with: .color(.white.opacity(0.9)))
        // Head
        c.fill(Ellipse().path(in: CGRect(x: -10, y: -44, width: 20, height: 20)),
               with: .color(skin))
        // Santa hat
        var hat = Path()
        hat.move(to: CGPoint(x: -11, y: -42))
        hat.addQuadCurve(to: CGPoint(x: 13, y: -58), control: CGPoint(x: 6, y: -56))
        hat.addLine(to: CGPoint(x: 11, y: -42))
        hat.closeSubpath()
        c.fill(hat, with: .color(coat))
        c.fill(RoundedRectangle(cornerRadius: 3)
                .path(in: CGRect(x: -12, y: -45, width: 24, height: 6)),
               with: .color(.white))
        c.fill(Ellipse().path(in: CGRect(x: 10, y: -62, width: 8, height: 8)),
               with: .color(.white))
        // Scarf
        c.fill(RoundedRectangle(cornerRadius: 4)
                .path(in: CGRect(x: -12, y: -26, width: 24, height: 7)),
               with: .color(Color(red: 0.16, green: 0.48, blue: 0.30)))

        // Arm — points toward the last throw for 0.5s, then rests
        var angle = -0.5 // resting pose
        if let lt = lastThrow {
            let age = t - lt.t0
            if age < 0.5 {
                angle = atan2(lt.point.y - (base.y - 20), lt.point.x - base.x)
                // swing-in at the start of the throw
                angle *= min(1, age / 0.08 + 0.2)
            }
        }
        let hand = CGPoint(x: cos(angle) * 22, y: -18 + sin(angle) * 22)
        var arm = Path()
        arm.move(to: CGPoint(x: 0, y: -18))
        arm.addLine(to: hand)
        c.stroke(arm, with: .color(coat), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        c.fill(Ellipse().path(in: CGRect(x: hand.x - 5, y: hand.y - 5, width: 10, height: 10)),
               with: .color(.white))
    }
}
