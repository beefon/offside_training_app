import SwiftUI

let PW: Double = 680
let M: Double = 34              // side / bottom margin
let MT: Double = 80             // top margin has extra headroom for labels behind the goal
let MB: Double = 34
let FIELD_LEN: Double = 687.4   // playing-field length (goal line to goal line)
let PH: Double = MT + FIELD_LEN + MB

private func fx(_ x: Double) -> CGFloat { CGFloat(M + x * (PW - 2 * M)) }
private func fy(_ y: Double) -> CGFloat { CGFloat(MT + y * FIELD_LEN) }

struct PitchView: View {
    @EnvironmentObject var app: AppModel
    @EnvironmentObject var game: OffsideGame

    var body: some View {
        if game.phase == .live || game.phase == .replay {
            TimelineView(.animation) { timeline in
                canvas(now: timeline.date)
            }
        } else {
            canvas(now: Date())
        }
    }

    private func canvas(now: Date) -> some View {
        Canvas { context, size in
            let s = size.width / CGFloat(PW)
            context.scaleBy(x: s, y: s)
            draw(&context, now: now, scale: s)
        }
    }

    // MARK: - Scene

    private func draw(_ context: inout GraphicsContext, now: Date, scale: CGFloat) {
        drawPitch(&context)
        let sc = game.scenario
        let live = (game.phase == .live || game.phase == .replay)
        let progress = game.progress(at: now)

        if live {
            drawRunPaths(&context, players: sc.red, color: Theme.red)
            drawRunPaths(&context, players: sc.blue, color: Theme.blue)
        }

        let secondLast = computeSecondLast(sc)
        let subject = sc.red[sc.subject]

        for p in sc.blue {
            let pos = renderPos(p, live: live, progress: progress)
            let ring: Color? = (game.phase == .result && !sc.exempt && p == secondLast)
                ? Color.white : nil
            drawPlayer(&context, pos: pos, fill: Theme.blue, stroke: Color.black.opacity(0.28),
                       number: p.n, radius: 15, ring: ring)
        }

        let gkPos = renderPos(sc.gk, live: live, progress: progress)
        let gkRing: Color? = (game.phase == .result && !sc.exempt && sc.gk == secondLast)
            ? Color.white : nil
        drawPlayer(&context, pos: gkPos, fill: Theme.amber, stroke: Color(hex: 0x8a6d12),
                   number: sc.gk.n, radius: 16, ring: gkRing)

        for p in sc.red {
            let pos = renderPos(p, live: live, progress: progress)
            let ring: Color? = (game.phase == .result && p == subject)
                ? Color(hex: 0xffe08a) : nil
            drawPlayer(&context, pos: pos, fill: Theme.red, stroke: Color.black.opacity(0.28),
                       number: p.n, radius: 15, ring: ring)
        }

        if game.phase == .result && !sc.exempt {
            drawOffsideLine(&context, sc: sc, secondLast: secondLast)
        }

        let ballPos = ballPosition(sc: sc, progress: progress)
        drawBall(&context, pos: ballPos)

        drawTouchMarker(&context, sc: sc, progress: progress, canvasScale: scale)
    }

    // MARK: - Geometry helpers

    private func computeSecondLast(_ sc: Scenario) -> PlayerData {
        var opps = sc.blue + [sc.gk]
        opps.sort { $0.y < $1.y }
        return opps.count > 1 ? opps[1] : opps[0]
    }

    private func renderPos(_ p: PlayerData, live: Bool, progress: Double) -> PointData {
        if live, let rx = p.runX, let ry = p.runY {
            let e = 1 - pow(1 - progress, 3)
            return PointData(x: p.x + (rx - p.x) * e, y: p.y + (ry - p.y) * e)
        }
        return PointData(x: p.x, y: p.y)
    }

    private func ballPath(_ sc: Scenario) -> [PointData] {
        var pts: [PointData] = []
        pts.append(sc.ballStart ?? sc.ball)
        for v in sc.via {
            pts.append(PointData(x: v.x, y: v.y))
        }
        if let target = sc.passTarget {
            pts.append(target)
        } else {
            let s = sc.red[sc.subject]
            pts.append(PointData(x: s.x, y: s.y))
        }
        return pts
    }

    private func interpolate(_ path: [PointData], _ t: Double) -> PointData {
        guard let first = path.first else { return PointData(x: 0.5, y: 0.5) }
        let segs = path.count - 1
        if segs <= 0 { return first }
        let pos = t * Double(segs)
        let i = min(Int(floor(pos)), segs - 1)
        let f = pos - Double(i)
        let e = 1 - pow(1 - f, 3)
        let p0 = path[i]
        let p1 = path[i + 1]
        return PointData(x: p0.x + (p1.x - p0.x) * e, y: p0.y + (p1.y - p0.y) * e)
    }

    private func ballPosition(sc: Scenario, progress: Double) -> PointData {
        let path = ballPath(sc)
        switch game.phase {
        case .setup:
            return path.first ?? sc.ball
        case .result:
            return path.last ?? sc.ball
        case .live, .replay:
            return interpolate(path, progress)
        }
    }

    private func localizedViaLabel(_ raw: String) -> String {
        app.data.offside.viaLabels[app.lang]?[raw] ?? raw
    }

    // MARK: - Pitch drawing

    private func drawPitch(_ context: inout GraphicsContext) {
        context.fill(Path(CGRect(x: 0, y: 0, width: PW, height: PH)), with: .color(Theme.green))

        let stripes = 10
        for i in 0..<stripes where i % 2 == 1 {
            let w = PW / Double(stripes)
            context.fill(
                Path(CGRect(x: Double(i) * w, y: 0, width: w, height: PH)),
                with: .color(.white.opacity(0.045))
            )
        }

        context.stroke(
            Path(CGRect(x: M, y: MT, width: PW - 2 * M, height: FIELD_LEN)),
            with: .color(Theme.lineColor), lineWidth: 2.5
        )

        var mid = Path()
        mid.move(to: CGPoint(x: M, y: fy(0.5)))
        mid.addLine(to: CGPoint(x: PW - M, y: fy(0.5)))
        context.stroke(mid, with: .color(Theme.lineColor), lineWidth: 2.5)

        context.stroke(
            Path(ellipseIn: CGRect(x: fx(0.5) - 62, y: fy(0.5) - 62, width: 124, height: 124)),
            with: .color(Theme.lineColor), lineWidth: 2.5
        )
        context.fill(
            Path(ellipseIn: CGRect(x: fx(0.5) - 3.5, y: fy(0.5) - 3.5, width: 7, height: 7)),
            with: .color(Theme.lineColor)
        )

        drawBox(&context, endY: 0)
        drawBox(&context, endY: 1)
        drawGoal(&context, endY: 0)
        drawGoal(&context, endY: 1)

        let corners: [(CGFloat, CGFloat)] = [
            (CGFloat(M), CGFloat(MT)),
            (CGFloat(PW - M), CGFloat(MT)),
            (CGFloat(M), CGFloat(PH - MB)),
            (CGFloat(PW - M), CGFloat(PH - MB))
        ]
        for (cx, cy) in corners {
            context.stroke(
                Path(ellipseIn: CGRect(x: cx - 9, y: cy - 9, width: 18, height: 18)),
                with: .color(Theme.lineColor), lineWidth: 2
            )
        }
    }

    private func drawBox(_ context: inout GraphicsContext, endY: Double) {
        let isTop = endY == 0
        let paW = (PW - 2 * M) * 0.593
        let paH = FIELD_LEN * 0.157
        let gaW = (PW - 2 * M) * 0.269
        let gaH = FIELD_LEN * 0.052

        let paY = isTop ? MT : (PH - MB - paH)
        let gaY = isTop ? MT : (PH - MB - gaH)

        context.stroke(
            Path(CGRect(x: fx(0.5) - paW / 2, y: paY, width: paW, height: paH)),
            with: .color(Theme.lineColor), lineWidth: 2
        )
        context.stroke(
            Path(CGRect(x: fx(0.5) - gaW / 2, y: gaY, width: gaW, height: gaH)),
            with: .color(Theme.lineColor), lineWidth: 2
        )

        let spotY = isTop
            ? MT + FIELD_LEN * 0.105
            : PH - MB - FIELD_LEN * 0.105
        context.fill(
            Path(ellipseIn: CGRect(x: fx(0.5) - 3, y: spotY - 3, width: 6, height: 6)),
            with: .color(Theme.lineColor)
        )

        let arcR = (PW - 2 * M) * 0.12
        let spot = CGPoint(x: fx(0.5), y: spotY)
        let start = isTop ? 0.24 * Double.pi : 1.24 * Double.pi
        let end = isTop ? 0.76 * Double.pi : 1.76 * Double.pi
        var arc = Path()
        arc.addArc(center: spot, radius: arcR,
                   startAngle: .radians(start), endAngle: .radians(end), clockwise: false)
        context.stroke(arc, with: .color(Theme.lineColor), lineWidth: 2)
    }

    private func drawGoal(_ context: inout GraphicsContext, endY: Double) {
        let gw = (PW - 2 * M) * 0.13
        let base = endY == 0 ? MT - 8 : PH - MB
        let rect = CGRect(x: fx(0.5) - gw / 2, y: base, width: gw, height: 8)
        context.fill(Path(rect), with: .color(Color(hex: 0xe8ece8)))
        context.stroke(Path(rect), with: .color(Color(hex: 0xcfd6cf)), lineWidth: 1.5)
    }

    // MARK: - Entities

    private func drawPlayer(_ context: inout GraphicsContext, pos: PointData, fill: Color, stroke: Color,
                            number: Int, radius: Double, ring: Color?) {
        let c = CGPoint(x: fx(pos.x), y: fy(pos.y))
        let r = CGFloat(radius)

        context.fill(
            Path(ellipseIn: CGRect(x: c.x + 2 - r, y: c.y + 2 - r, width: 2 * r, height: 2 * r)),
            with: .color(.black.opacity(0.22))
        )
        let body = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        context.fill(body, with: .color(fill))
        context.stroke(body, with: .color(stroke), lineWidth: 2.5)

        if let ring {
            let rr = r + 5
            context.stroke(
                Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr)),
                with: .color(ring), lineWidth: 3
            )
        }

        let label = Text("\(number)")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color.white)
        context.draw(label, at: c, anchor: .center)
    }

    private func drawBall(_ context: inout GraphicsContext, pos: PointData) {
        let c = CGPoint(x: fx(pos.x), y: fy(pos.y))
        context.fill(
            Path(ellipseIn: CGRect(x: c.x + 1.5 - 7, y: c.y + 1.5 - 7, width: 14, height: 14)),
            with: .color(.black.opacity(0.25))
        )
        let ball = Path(ellipseIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14))
        context.fill(ball, with: .color(.white))
        context.stroke(ball, with: .color(Color(hex: 0x222222)), lineWidth: 1.5)
    }

    private func drawRunPaths(_ context: inout GraphicsContext, players: [PlayerData], color: Color) {
        for p in players {
            guard let rx = p.runX, let ry = p.runY else { continue }
            let from = CGPoint(x: fx(p.x), y: fy(p.y))
            let to = CGPoint(x: fx(rx), y: fy(ry))

            var line = Path()
            line.move(to: from)
            line.addLine(to: to)
            context.stroke(line, with: .color(color.opacity(0.55)),
                           style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

            let ang = atan2(to.y - from.y, to.x - from.x)
            let headLen: CGFloat = 9
            let a1 = CGPoint(x: to.x - headLen * cos(ang - 0.4),
                             y: to.y - headLen * sin(ang - 0.4))
            let a2 = CGPoint(x: to.x - headLen * cos(ang + 0.4),
                             y: to.y - headLen * sin(ang + 0.4))
            var head = Path()
            head.move(to: to)
            head.addLine(to: a1)
            head.addLine(to: a2)
            head.closeSubpath()
            context.fill(head, with: .color(color.opacity(0.7)))
        }
    }

    private func drawOffsideLine(_ context: inout GraphicsContext, sc: Scenario, secondLast: PlayerData) {
        let lineY = min(sc.ball.y, secondLast.y)
        let y = fy(lineY)

        var line = Path()
        line.move(to: CGPoint(x: fx(0) + 6, y: y))
        line.addLine(to: CGPoint(x: fx(1) - 6, y: y))
        context.stroke(line, with: .color(Theme.offsideLine),
                       style: StrokeStyle(lineWidth: 3, dash: [10, 8]))

        let label = app.lang == "ru" ? "ЛИНИЯ ОФСАЙДА" : "OFFSIDE LINE"
        let textW = CGFloat(label.count) * 7.0 + 16
        let labelY = max(y - 22, 2)
        let rect = CGRect(x: fx(0) + 8, y: labelY, width: textW, height: 18)
        context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(.black.opacity(0.55)))
        let text = Text(label)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color(hex: 0xffe08a))
        context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
    }

    private func drawTouchMarker(_ context: inout GraphicsContext, sc: Scenario, progress: Double, canvasScale: CGFloat) {
        let touchItems = sc.via.enumerated().filter { $0.element.touch }
        guard let last = touchItems.last else { return }
        let path = ballPath(sc)
        let segs = path.count - 1
        guard segs > 0 else { return }

        let touchT = Double(last.offset + 1) / Double(segs)
        let reached: Bool
        switch game.phase {
        case .setup: reached = false
        case .result: reached = true
        case .live, .replay: reached = progress >= touchT
        }
        guard reached else { return }

        let via = last.element
        let c = CGPoint(x: fx(via.x), y: fy(via.y))
        let r: CGFloat = 25
        context.stroke(
            Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
            with: .color(Theme.offsideLine.opacity(0.65)), lineWidth: 3.5
        )

        if let raw = via.label {
            let label = localizedViaLabel(raw)
            // Match the scenario-description text size (~15 pt on screen), independent of pitch scale.
            let fontSize = 15 / max(canvasScale, 0.01)
            let k = fontSize / 13
            let w = (CGFloat(label.count) * 7.0 + 18) * k
            let h = 25 * k
            let maxX = fx(1) - w - 4
            // Always place the callout label behind (above) the top goal line so it never obscures the pitch.
            var y = CGFloat(MT) - 8 - h - fontSize * 0.25
            y = max(y, 4)
            let rect = CGRect(
                x: max(fx(0) + 4, min(maxX, c.x - w / 2)),
                y: y,
                width: w,
                height: h
            )
            context.fill(Path(roundedRect: rect, cornerRadius: 7 * k), with: .color(.black.opacity(0.72)))
            let text = Text(label)
                .font(.system(size: fontSize, weight: .bold))
                .foregroundStyle(Color(hex: 0xffe08a))
            context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
        }
    }
}
