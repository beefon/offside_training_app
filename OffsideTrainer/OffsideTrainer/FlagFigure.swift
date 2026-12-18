import SwiftUI

struct FlagFigure: View {
    let angle: Double?

    var body: some View {
        if let angle {
            Canvas { context, size in
                let sx = size.width / 140.0
                let sy = size.height / 150.0
                context.scaleBy(x: sx, y: sy)

                // ground
                var ground = Path()
                ground.move(to: CGPoint(x: 10, y: 134))
                ground.addLine(to: CGPoint(x: 130, y: 134))
                context.stroke(ground, with: .color(Color.gray.opacity(0.6)), lineWidth: 2)

                // shadow under feet
                context.fill(
                    Path(ellipseIn: CGRect(x: 40, y: 128, width: 30, height: 6)),
                    with: .color(.black.opacity(0.12))
                )

                // head
                let head = Path(ellipseIn: CGRect(x: 42, y: 29, width: 26, height: 26))
                context.fill(head, with: .color(Theme.amber))
                context.stroke(head, with: .color(Color(hex: 0x8a6d12)), lineWidth: 2)

                // body
                var body = Path()
                body.move(to: CGPoint(x: 55, y: 55))
                body.addLine(to: CGPoint(x: 55, y: 100))
                context.stroke(body, with: .color(Color(hex: 0x334155)),
                               style: StrokeStyle(lineWidth: 7, lineCap: .round))

                // legs
                var leg1 = Path()
                leg1.move(to: CGPoint(x: 55, y: 100))
                leg1.addLine(to: CGPoint(x: 43, y: 128))
                context.stroke(leg1, with: .color(Color(hex: 0x334155)),
                               style: StrokeStyle(lineWidth: 6, lineCap: .round))
                var leg2 = Path()
                leg2.move(to: CGPoint(x: 55, y: 100))
                leg2.addLine(to: CGPoint(x: 67, y: 128))
                context.stroke(leg2, with: .color(Color(hex: 0x334155)),
                               style: StrokeStyle(lineWidth: 6, lineCap: .round))

                // arm
                let hand = CGPoint(x: 78, y: 66)
                var arm = Path()
                arm.move(to: CGPoint(x: 55, y: 68))
                arm.addLine(to: hand)
                context.stroke(arm, with: .color(Color(hex: 0x334155)),
                               style: StrokeStyle(lineWidth: 5, lineCap: .round))

                // flag
                let rad = angle * .pi / 180.0
                let length = 54.0
                let tip = CGPoint(x: hand.x + length * cos(rad), y: hand.y - length * sin(rad))
                var pole = Path()
                pole.move(to: hand)
                pole.addLine(to: tip)
                context.stroke(pole, with: .color(Color(hex: 0x1f2937)),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round))

                let baseBack = 22.0
                let bx = tip.x - baseBack * cos(rad)
                let by = tip.y + baseBack * sin(rad)
                let nx = cos(rad + .pi / 2)
                let ny = -sin(rad + .pi / 2)
                var cloth = Path()
                cloth.move(to: tip)
                cloth.addLine(to: CGPoint(x: bx + nx * 11, y: by + ny * 11))
                cloth.addLine(to: CGPoint(x: bx - nx * 11, y: by - ny * 11))
                cloth.closeSubpath()
                context.fill(cloth, with: .color(Theme.red))
            }
            .aspectRatio(140.0 / 150.0, contentMode: .fit)
        } else {
            Text("🏃")
                .font(.system(size: 40))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
