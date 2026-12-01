import AppKit

// Original typographic layout; no generated illustration or modified game art.
let width = 1600, height = 480
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}
func line(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ ink: NSColor, _ weight: CGFloat = 1) {
    ink.setStroke(); let p = NSBezierPath(); p.move(to: NSPoint(x:x,y:y)); p.line(to:NSPoint(x:x2,y:y2)); p.lineWidth = weight; p.stroke()
}
func text(_ value: String, _ size: CGFloat, _ y: CGFloat, _ ink: NSColor, _ font: String, _ tracking: CGFloat) {
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont(name:font,size:size)!, .foregroundColor: ink, .kern: tracking]
    let s = NSAttributedString(string:value, attributes:attrs)
    s.draw(at:NSPoint(x:(CGFloat(width)-s.size().width)/2,y:y))
}
color(0x17282d).setFill(); NSRect(x:0,y:0,width:width,height:height).fill()
for x in stride(from: 0, through: width, by: 40) { line(CGFloat(x),0,CGFloat(x),480,color(0xc6d887,0.045)) }
for y in stride(from: 0, through: height, by: 40) { line(0,CGFloat(y),1600,CGFloat(y),color(0xc6d887,0.045)) }
color(0xd6bb79,0.5).setStroke(); NSBezierPath(rect:NSRect(x:24,y:24,width:1552,height:432)).stroke()
color(0xd6bb79,0.22).setStroke(); NSBezierPath(rect:NSRect(x:33,y:33,width:1534,height:414)).stroke()
for x: CGFloat in [65,1535] { for y: CGFloat in [65,415] {
    line(x-10,y,x+10,y,color(0xc6d887,0.7)); line(x,y-10,x,y+10,color(0xc6d887,0.7))
} }
text("P R O J E C T :", 30, 337, color(0xc6d887), "CourierNewPSMT", 5)
text("THESEUS", 172, 136, color(0xe8e2cf), "Georgia-Bold", 10)
line(440,104,1160,104,color(0xd6bb79,0.7))
for x in stride(from: 680, through: 920, by: 40) { line(CGFloat(x),94,CGFloat(x),114,color(0xd6bb79,0.7)) }
NSGraphicsContext.restoreGraphicsState()
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
