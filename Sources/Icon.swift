import AppKit

func chaos(_ size: CGFloat = 18) -> NSImage {
    let image = NSImage(size:NSSize(width:size,height:size),flipped:false) { rect in
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.translateBy(x:size/2,y:size/2)
        ctx.scaleBy(x:size/18,y:size/18)
        ctx.setLineWidth(1.35)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(NSColor.black.cgColor)
        for _ in 0..<4 {
            ctx.move(to:.zero)
            ctx.addLine(to:CGPoint(x:0,y:8))
            ctx.move(to:CGPoint(x:-2.5,y:5.5))
            ctx.addLine(to:CGPoint(x:0,y:8))
            ctx.addLine(to:CGPoint(x:2.5,y:5.5))
            ctx.rotate(by:.pi/2)
        }
        ctx.strokePath()
        return true
    }
    image.isTemplate = true
    return image
}
