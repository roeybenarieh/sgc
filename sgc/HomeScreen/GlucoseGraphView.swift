//
//  GlucoseGraphView.swift
//  sgc
//

import UIKit

/// Line graph of the glucose readings of the last 3 hours. The target range is shaded.
final class GlucoseGraphView: UIView {

    /// the readings to draw, in any order. Readings older than 3 hours are not drawn.
    var readings: [glucoseReading] = [] {
        didSet { setNeedsDisplay() }
    }

    private let span: TimeInterval = 3 * 60 * 60

    init() {
        super.init(frame: .zero)
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 12
        contentMode = .redraw
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func draw(_ rect: CGRect) {
        let now = Date()
        let start = now.addingTimeInterval(-span)
        let points = readings
            .filter { $0.time >= start && $0.time <= now.addingTimeInterval(120) }
            .sorted { $0.time < $1.time }

        let labelHeight: CGFloat = 16
        let plot = CGRect(x: 12, y: 12, width: bounds.width - 24, height: bounds.height - 24 - labelHeight)
        let values = points.map { Double($0.value) } + [Double(minGlucose), Double(maxGlucose)]
        let low = values.min()! - 10
        let high = values.max()! + 10

        func x(_ time: Date) -> CGFloat {
            plot.minX + CGFloat(time.timeIntervalSince(start) / span) * plot.width
        }
        func y(_ value: Double) -> CGFloat {
            plot.maxY - CGFloat((value - low) / (high - low)) * plot.height
        }

        // target range
        let bandTop = y(Double(maxGlucose))
        let bandBottom = y(Double(minGlucose))
        UIColor.systemGreen.withAlphaComponent(0.15).setFill()
        UIBezierPath(rect: CGRect(x: plot.minX, y: bandTop, width: plot.width, height: bandBottom - bandTop)).fill()

        // readings
        let line = UIBezierPath()
        for (index, reading) in points.enumerated() {
            let point = CGPoint(x: x(reading.time), y: y(Double(reading.value)))
            if index == 0 {
                line.move(to: point)
            }
            else {
                line.addLine(to: point)
            }
        }
        line.lineWidth = 2
        UIColor.systemBlue.setStroke()
        line.stroke()
        UIColor.systemBlue.setFill()
        for reading in points {
            UIBezierPath(arcCenter: CGPoint(x: x(reading.time), y: y(Double(reading.value))), radius: 2.5,
                         startAngle: 0, endAngle: .pi * 2, clockwise: true).fill()
        }

        // labels
        let font = UIFont.preferredFont(forTextStyle: .caption2)
        let attributes: [NSAttributedString.Key: Any] = [.font: font,
                                                          .foregroundColor: UIColor.secondaryLabel]
        ("3 h ago" as NSString).draw(at: CGPoint(x: plot.minX, y: plot.maxY + 2), withAttributes: attributes)
        let nowLabel = "now" as NSString
        nowLabel.draw(at: CGPoint(x: plot.maxX - nowLabel.size(withAttributes: attributes).width, y: plot.maxY + 2),
                      withAttributes: attributes)
        // the limits go just inside the top and bottom of the band, or just outside it when the band is too thin for both
        let limitAttributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.label]
        let fitsInside = bandBottom - bandTop >= 2 * font.lineHeight + 4
        let highY = fitsInside ? bandTop + 2 : bandTop - font.lineHeight - 2
        let lowY = fitsInside ? bandBottom - font.lineHeight - 2 : bandBottom + 2
        ("\(maxGlucose)" as NSString).draw(at: CGPoint(x: plot.minX + 4, y: highY), withAttributes: limitAttributes)
        ("\(minGlucose)" as NSString).draw(at: CGPoint(x: plot.minX + 4, y: lowY), withAttributes: limitAttributes)
        if points.isEmpty {
            ("no readings in the last 3 hours" as NSString).draw(at: CGPoint(x: plot.minX, y: plot.midY),
                                                                 withAttributes: attributes)
        }
    }
}
