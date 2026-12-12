import SwiftUI

/// All measurements, matching and the focus interval arrive in one value.
/// The canvas only scales normalized drawing coordinates into the available space.
struct PronunciationMapView: View {
    let map: UnifiedPronunciationMap
    let previous: Bool
    let recording: Bool
    let cursor: Double?
    let chinese: Bool
    @ScaledMetric(relativeTo: .caption) private var labelSize: CGFloat = 12

    private func t(_ zh: String, _ en: String) -> String { chinese ? zh : en }
    private var myLabel: String {
        if recording { return t("我 · 正在说", "Me · live") }
        return previous ? t("我 · 上一遍","Me · previous") : t("我 · 这一次","Me · current")
    }
    private var guide: String {
        if map.attempt == nil {
            return recording ? t("等待声音，准备好就开口。","Start speaking when you're ready.") :
                t("从左往右看。开口后，你的声音会出现在下面。","Read from left to right. Your voice will appear below.")
        }
        if map.emphasis != nil {
            return t("先看白框里，上下两行哪里不同？","Look inside the white box first.")
        }
        return map.hasTrace ? t("看两条亮线往哪走，不用追求一样高。","Follow the direction of the lines at your own pitch.") :
            t("看亮的地方从哪里开始，在哪里结束。","Notice where the bright parts begin and end.")
    }
    var body: some View {
        let labelH = max(26, labelSize * 1.7)
        let bandH: CGFloat = 89
        let laneH = labelH + bandH
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(t("开头","Start"))
                Spacer()
                Text(t("中间","Middle"))
                Spacer()
                Text(t("收尾","End"))
            }
            .font(.caption).foregroundStyle(SayLumeTheme.creamMuted)
            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    let w = size.width
                    let top = CGRect(x: 0, y: labelH, width: w, height: bandH)
                    let bottom = top.offsetBy(dx: 0, dy: laneH)
                    for rect in [top,bottom] {
                        ctx.fill(Path(roundedRect: rect, cornerRadius: 10), with: .color(SayLumeTheme.night))
                        for fraction in [CGFloat(1)/3, CGFloat(2)/3] {
                            let x = w * fraction
                            var mark = Path()
                            mark.move(to: CGPoint(x: x, y: rect.minY))
                            mark.addLine(to: CGPoint(x: x, y: rect.maxY))
                            ctx.stroke(mark, with: .color(.white.opacity(0.16)), style: StrokeStyle(lineWidth: 1, dash: [2,4]))
                        }
                    }
                    paint(map.reference, in: top, model: true, context: &ctx)
                    if let other = map.attempt { paint(other, in: bottom, model: false, context: &ctx) }
                    if let span = map.emphasis {
                        let start = CGFloat(span.lowerBound) * w
                        let end = CGFloat(span.upperBound) * w
                        let box = CGRect(x: start + 1, y: labelH+1, width: max(2,end-start-2),
                                         height: bottom.maxY-labelH-2)
                        let outline = Path(roundedRect: box, cornerRadius: 8)
                        ctx.fill(outline, with: .color(Color.white.opacity(0.07)))
                        ctx.stroke(outline, with: .color(.white.opacity(0.92)), lineWidth: 1.7)
                    }
                    if let cursor {
                        let x = w * CGFloat(cursor)
                        let line = CGRect(x: x-1, y: labelH, width: 2, height: bottom.maxY-labelH)
                        ctx.fill(Path(line), with: .color(.white))
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    tag(t("示范", "Model"), symbol: "diamond.fill", color: SayLumeTheme.jade)
                        .frame(height: labelH)
                    Color.clear.frame(height: bandH)
                    tag(myLabel, symbol: "circle.fill", color: SayLumeTheme.amber)
                        .frame(height: labelH)
                    ZStack {
                        if map.attempt == nil {
                            Text(recording ? t("等你开口","Ready when you are") : t("在这里看见你的声音","Your voice will appear here"))
                                .multilineTextAlignment(.center)
                                .font(.subheadline).foregroundStyle(SayLumeTheme.creamMuted)
                        }
                    }.frame(maxWidth: .infinity).frame(height: bandH)
                }
            }
            .frame(height: laneH*2)
            .accessibilityHidden(true)
            Text(guide)
                .font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
            Text(map.hasTrace ?
                 t("每行里越亮的地方，声音越强。亮线表示升降，断开处看不清音高。","Brighter parts of each row show stronger sound. The line follows pitch and breaks where pitch is unclear.") :
                 t("每行里越亮的地方，声音越强。","Brighter parts of each row show stronger sound."))
                .font(.footnote).foregroundStyle(SayLumeTheme.creamMuted)
        }
        .padding(14)
        .background(SayLumeTheme.surface, in: RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(t("上方是示范，下方是","Model above. Below, ") + myLabel + t("。 ", ". ") + guide)
    }

    private func tag(_ title: String, symbol: String, color: Color) -> some View {
        Label(title, systemImage: symbol)
            .font(.caption.bold()).foregroundStyle(color)
            .padding(.horizontal,5)
            .background(SayLumeTheme.surface, in: Capsule())
    }

    private func paint(_ lane: UnifiedPronunciationMap.Lane, in rect: CGRect,
                       model: Bool, context: inout GraphicsContext) {
        let tint = model ? SayLumeTheme.jade : SayLumeTheme.amber
        let dx = rect.width / CGFloat(max(1,lane.cells.count))
        let dy = rect.height / 24
        var ink = Array(repeating: Path(), count: 16)
        for (i, column) in lane.cells.enumerated() {
            for (j, value) in column.enumerated() where value >= 8 {
                let level = min(15, Int(value)/16)
                let area = CGRect(x: CGFloat(i)*dx, y: rect.maxY-CGFloat(j+1)*dy,
                                  width: dx+0.35, height: dy+0.35)
                ink[level].addRect(area)
            }
        }
        context.drawLayer { layer in
            layer.clip(to: Path(roundedRect: rect, cornerRadius: 10))
            for i in ink.indices {
                let amount = Double(i+1)/16
                layer.fill(ink[i], with: .color(tint.opacity(amount * amount * 0.83)))
            }
            var path = Path()
            var connected = false
            for (i, height) in lane.contour.enumerated() {
                guard let height else { connected = false; continue }
                let point = CGPoint(x: (CGFloat(i)+0.5)*dx, y: rect.maxY-7-CGFloat(height)*(rect.height-14))
                if connected { path.addLine(to: point) } else { path.move(to: point) }
                connected = true
            }
            let stroke = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round,
                                     dash: model ? [5,4] : [])
            layer.stroke(path, with: .color(.black.opacity(0.58)), lineWidth: 4.5)
            layer.stroke(path, with: .color(SayLumeTheme.cream), style: stroke)
            if lane.end > 0 {
                let cap = CGRect(x: max(0,rect.width*CGFloat(lane.end)-2.5), y: rect.minY+6,
                                 width: 2.5, height: rect.height-12)
                layer.fill(Path(cap), with: .color(tint))
            }
        }
    }
}
