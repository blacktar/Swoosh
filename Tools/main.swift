import AppKit
for base in [16,32,128,256,512] {
    for scale in 1...2 {
        let n = base*scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        let r = CGRect(x:0,y:0,width:n,height:n)
        let unit = CGFloat(n)/100
        NSColor(white:0.94,alpha:1).setFill()
        NSBezierPath(roundedRect:r.insetBy(dx:8*unit,dy:8*unit),xRadius:19*unit,yRadius:19*unit).fill()
        chaos(64*unit).draw(in:r.insetBy(dx:18*unit,dy:18*unit))
        let file = "work/Swoosh.iconset/icon_\(base)x\(base)" + (scale==2 ? "@2x":"") + ".png"
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:file))
    }
}
func countBytes(_ n:Int) -> Data {
    withUnsafeBytes(of: UInt32(n).bigEndian) { Data($0) }
}
var body = Data()
for (kind,name) in [("icp4","16x16"),("ic11","16x16@2x"),("icp5","32x32"),("ic12","32x32@2x"),("ic07","128x128"),("ic13","128x128@2x"),("ic08","256x256"),("ic14","256x256@2x"),("ic09","512x512"),("ic10","512x512@2x")] {
    let png = try Data(contentsOf:URL(fileURLWithPath:"work/Swoosh.iconset/icon_"+name+".png"))
    body += Data(kind.utf8)+countBytes(png.count+8)+png
}
try (Data("icns".utf8)+countBytes(body.count+8)+body).write(to:URL(fileURLWithPath:"outputs/Swöösh.app/Contents/Resources/Swoosh.icns"))
