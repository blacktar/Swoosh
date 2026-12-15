import CoreGraphics
import Foundation

// Accessibility and Quartz share a top-left origin, with positive y down.
enum Layout {
    // Arrow indices run clockwise in 45-degree steps from right.
    static let requestedArrow = [4, 0, 6, 2]

    static func flip(_ rect: CGRect, top: CGFloat) -> CGRect {
        CGRect(x:rect.minX, y:top-rect.maxY, width:rect.width, height:rect.height)
    }

    static func source(_ w: CGRect, _ frames: [CGRect]) -> Int {
        func score(_ r: CGRect) -> CGFloat {
            let i = r.intersection(w)
            if !i.isEmpty { return i.width * i.height }
            return -hypot(max(0,r.minX-w.midX,w.midX-r.maxX),max(0,r.minY-w.midY,w.midY-r.maxY))
        }
        return frames.indices.max { score(frames[$0]) < score(frames[$1]) }!
    }

    static func next(_ i: Int, _ d: Int, _ frames: [CGRect]) -> Int? {
        let a = frames[i]
        var best: (Int, CGFloat)?
        for (j,b) in frames.enumerated() where j != i {
            let horizontal = d < 2
            let gap = [a.minX-b.maxX,b.minX-a.maxX,a.minY-b.maxY,b.minY-a.maxY][d]
            guard gap >= 0 else { continue }
            let overlap = horizontal ? min(a.maxY,b.maxY)-max(a.minY,b.minY) : min(a.maxX,b.maxX)-max(a.minX,b.minX)
            let offset = abs(horizontal ? a.midY-b.midY : a.midX-b.midX)
            let cost = gap + offset * 0.25 + (overlap <= 0 ? 1e8 - overlap : 0)
            if best == nil || cost < best!.1 { best = (j,cost) }
        }
        return best?.0
    }

    static func place(_ w: CGRect, from a: CGRect, to b: CGRect) -> CGRect {
        func position(_ x: CGFloat,_ room: CGFloat,_ free: CGFloat) -> CGFloat {
            (free * (room > 0 ? min(1,max(0,x/room)) : 0.5)).rounded()
        }
        let width = min(w.width,b.width), height = min(w.height,b.height)
        return CGRect(x:b.minX+position(w.minX-a.minX,a.width-w.width,b.width-width),
                      y:b.minY+position(w.minY-a.minY,a.height-w.height,b.height-height),width:width,height:height)
    }
}
