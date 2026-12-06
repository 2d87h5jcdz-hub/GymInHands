import SwiftUI

// MARK: - Modelo (gerado por scripts/build_animations.py)

struct AnimPose: Codable {
    var hip: [Double]
    var torso: Double
    var head: Double
    var arms: [[Double]]
    var legs: [[Double]]
    var shrug: Double?
}

struct AnimProp: Codable {
    var kind: String
    var a: Double
    var b: Double
    var c: Double
    var d: Double
    var w: Double
}

struct ExerciseAnimation: Codable {
    var view: String
    var equipment: String
    var props: [AnimProp]
    var anchor: [[Double]]?
    var keyframes: [AnimPose]
    var up: Double
    var down: Double
    var alternate: Bool
    var cues: [String]
    var hands: [Int]?
}

final class AnimationLibrary {
    static let shared = AnimationLibrary()
    private let byId: [String: ExerciseAnimation]

    init(bundle: Bundle = .main) {
        if let url = bundle.url(forResource: "animations", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: ExerciseAnimation].self, from: data) {
            byId = decoded
        } else {
            byId = [:]
        }
    }

    func animation(for exerciseId: String) -> ExerciseAnimation? { byId[exerciseId] }
}

// MARK: - Esqueleto (mesmas medidas do script Python)

private enum Rig {
    static let torso = 52.0, neck = 8.0, head = 10.0
    static let upper = 28.0, lower = 26.0, thigh = 40.0, shin = 40.0
    static let shoulderW = 15.0, hipW = 8.0, ground = 185.0
    static let holdTop = 0.4, holdBottom = 0.6
}

private func vec(_ degrees: Double, _ length: Double) -> CGPoint {
    let r = degrees * .pi / 180
    return CGPoint(x: sin(r) * length, y: cos(r) * length)
}

private func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint { CGPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y) }

private struct Skeleton {
    var hip: CGPoint
    var shoulder: CGPoint
    var head: CGPoint
    var arms: [[CGPoint]] = []   // ombro, cotovelo, mão
    var legs: [[CGPoint]] = []   // quadril, joelho, pé

    init(pose: AnimPose, front: Bool) {
        hip = CGPoint(x: pose.hip[0], y: pose.hip[1])
        shoulder = hip + vec(pose.torso, Rig.torso)
        head = shoulder + vec(pose.head, Rig.neck + Rig.head)
        let shrug = pose.shrug ?? 0

        for (i, arm) in pose.arms.enumerated() {
            let offset = front ? (i == 0 ? -Rig.shoulderW : Rig.shoulderW) : 0
            let s = CGPoint(x: shoulder.x + offset, y: shoulder.y - shrug)
            let e = s + vec(arm[0], Rig.upper)
            arms.append([s, e, e + vec(arm[1], Rig.lower)])
        }
        for (i, leg) in pose.legs.enumerated() {
            let offset = front ? (i == 0 ? -Rig.hipW : Rig.hipW) : 0
            let h = CGPoint(x: hip.x + offset, y: hip.y)
            let k = h + vec(leg[0], Rig.thigh)
            legs.append([h, k, k + vec(leg[1], Rig.shin)])
        }
    }
}

private func lerp(_ a: AnimPose, _ b: AnimPose, _ t: Double) -> AnimPose {
    func m(_ x: Double, _ y: Double) -> Double { x + (y - x) * t }
    func limbs(_ p: [[Double]], _ q: [[Double]]) -> [[Double]] {
        var out: [[Double]] = []
        for i in 0..<min(p.count, q.count) {
            var joint: [Double] = []
            for j in 0..<min(p[i].count, q[i].count) {
                joint.append(m(p[i][j], q[i][j]))
            }
            out.append(joint)
        }
        return out
    }
    let hip: [Double] = [m(a.hip[0], b.hip[0]), m(a.hip[1], b.hip[1])]
    return AnimPose(hip: hip,
                    torso: m(a.torso, b.torso),
                    head: m(a.head, b.head),
                    arms: limbs(a.arms, b.arms),
                    legs: limbs(a.legs, b.legs),
                    shrug: m(a.shrug ?? 0, b.shrug ?? 0))
}

// MARK: - View

/// Boneco animado mostrando a execução no ritmo (ida em `up` s, volta em `down` s).
struct ExerciseAnimationView: View {
    let animation: ExerciseAnimation
    @State private var start = Date()
    @State private var paused = false
    @State private var pausedAt: Double = 0

    var body: some View {
        TimelineView(.animation(paused: paused)) { context in
            let elapsed = paused ? pausedAt : context.date.timeIntervalSince(start)
            Canvas { ctx, size in
                draw(in: &ctx, size: size, elapsed: elapsed)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(Rectangle())
        .onTapGesture {
            if paused {
                start = Date().addingTimeInterval(-pausedAt)
            } else {
                pausedAt = Date().timeIntervalSince(start)
            }
            paused.toggle()
        }
        .overlay(alignment: .bottomTrailing) {
            if paused {
                Image(systemName: "play.circle.fill")
                    .font(.title)
                    .foregroundStyle(.secondary)
                    .padding(8)
            }
        }
        .accessibilityLabel("Animação do exercício. Toque para pausar.")
    }

    private func pose(at elapsed: Double) -> AnimPose {
        let cycle = animation.up + Rig.holdTop + animation.down + Rig.holdBottom
        let rep = Int(elapsed / cycle)
        let t = elapsed.truncatingRemainder(dividingBy: cycle)
        func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }

        let progress: Double
        if t < animation.up {
            progress = ease(t / animation.up)
        } else if t < animation.up + Rig.holdTop {
            progress = 1
        } else if t < animation.up + Rig.holdTop + animation.down {
            progress = 1 - ease((t - animation.up - Rig.holdTop) / animation.down)
        } else {
            progress = 0
        }

        var a = animation.keyframes[0]
        var b = animation.keyframes[animation.keyframes.count - 1]
        if animation.alternate, rep % 2 == 1, a.arms.count == 2 {
            a.arms.swapAt(0, 1)
            b.arms.swapAt(0, 1)
        }
        return lerp(a, b, progress)
    }

    private func draw(in ctx: inout GraphicsContext, size: CGSize, elapsed: Double) {
        let scale = min(size.width, size.height) / 200
        ctx.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 200 * scale) / 2)
        ctx.scaleBy(x: scale, y: scale)

        let front = animation.view == "front"
        let body = Color.accentColor
        let farBody = Color.accentColor.opacity(0.45)
        let prop = Color.gray.opacity(0.35)
        let metal = Color.primary.opacity(0.75)

        func stroke(_ points: [CGPoint], _ color: Color, _ width: Double) {
            var path = Path()
            path.addLines(points)
            ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        // chão e aparelhos
        stroke([CGPoint(x: 0, y: Rig.ground), CGPoint(x: 200, y: Rig.ground)], prop, 2)
        for p in animation.props {
            if p.kind == "line" {
                stroke([CGPoint(x: p.a, y: p.b), CGPoint(x: p.c, y: p.d)], prop, p.w)
            } else {
                ctx.fill(Path(roundedRect: CGRect(x: p.a, y: p.b, width: p.c, height: p.d), cornerRadius: 3), with: .color(prop))
            }
        }

        let sk = Skeleton(pose: pose(at: elapsed), front: front)
        let holding = (animation.hands ?? [0, 1]).filter { $0 < sk.arms.count }
        let hands = holding.map { sk.arms[$0][2] }

        // cabos
        if let anchors = animation.anchor, !anchors.isEmpty,
           animation.equipment == "cable" || animation.equipment == "barbell" {
            for (i, h) in hands.enumerated() {
                let an = anchors[min(i, anchors.count - 1)]
                stroke([CGPoint(x: an[0], y: an[1]), h], Color.gray, 1)
            }
        }

        // membros do lado de trás (vista lateral) primeiro
        let far = front ? -1 : 1
        for (i, leg) in sk.legs.enumerated() { stroke(leg, i == far ? farBody : body, 8) }
        for (i, arm) in sk.arms.enumerated() where i == far { stroke(arm, farBody, 7) }
        stroke([sk.hip, sk.shoulder], body, 10)
        ctx.fill(Path(ellipseIn: CGRect(x: sk.head.x - Rig.head, y: sk.head.y - Rig.head,
                                        width: Rig.head * 2, height: Rig.head * 2)), with: .color(body))
        for (i, arm) in sk.arms.enumerated() where i != far { stroke(arm, body, 7) }

        // pesos
        switch animation.equipment {
        case "dumbbell":
            for h in hands {
                if front {
                    stroke([CGPoint(x: h.x - 7, y: h.y), CGPoint(x: h.x + 7, y: h.y)], metal, 4)
                    for dx in [-7.0, 7.0] {
                        ctx.fill(Path(roundedRect: CGRect(x: h.x + dx - 2.5, y: h.y - 6, width: 5, height: 12), cornerRadius: 1.5), with: .color(metal))
                    }
                } else {
                    ctx.fill(Path(ellipseIn: CGRect(x: h.x - 6, y: h.y - 6, width: 12, height: 12)), with: .color(metal))
                }
            }
        case "barbell":
            if front, hands.count == 2 {
                let l = hands[0], r = hands[1]
                stroke([CGPoint(x: l.x - 25, y: l.y), CGPoint(x: r.x + 25, y: r.y)], metal, 4)
                for p in [CGPoint(x: l.x - 22, y: l.y), CGPoint(x: r.x + 22, y: r.y)] {
                    ctx.fill(Path(roundedRect: CGRect(x: p.x - 3, y: p.y - 14, width: 6, height: 28), cornerRadius: 2), with: .color(metal))
                }
            } else if let h = hands.first {
                ctx.stroke(Path(ellipseIn: CGRect(x: h.x - 14, y: h.y - 14, width: 28, height: 28)), with: .color(metal), lineWidth: 4)
            }
        case "cable":
            for h in hands {
                ctx.fill(Path(ellipseIn: CGRect(x: h.x - 4, y: h.y - 4, width: 8, height: 8)), with: .color(metal))
            }
        default:
            break
        }
    }
}
