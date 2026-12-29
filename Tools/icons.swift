import AppKit
for case let path as String in FileManager.default.enumerator(atPath: ".")! where path.hasSuffix("Contents.json") && path.contains("iconset") {
    let file = URL(fileURLWithPath:path)
    let items = try JSONSerialization.jsonObject(with:Data(contentsOf:file)) as! [String:Any]
    for item in items["images"] as! [[String:Any]] {
        let scale = Double((item["scale"] as? String ?? "1x").dropLast())!
        let sizes = (item["size"] as! String).split(separator:"x").map{Double($0)! * scale}
        let w = sizes[0], h = sizes[1]
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:Int(w),pixelsHigh:Int(h),bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        NSColor(srgbRed:0.05,green:0.19,blue:0.17,alpha:1).setFill()
        NSRect(x:0,y:0,width:w,height:h).fill()
        let glyph = NSAttributedString(string:"♞",attributes:[.font:NSFont(name:"Apple Symbols",size:h*0.94)!, .foregroundColor:NSColor(srgbRed:0.91,green:0.99,blue:0.52,alpha:1)])
        glyph.draw(at:NSPoint(x:(w-glyph.size().width)/2,y:(h-glyph.size().height)/2))
        NSGraphicsContext.current = nil
        try bitmap.representation(using:.png,properties:[:])!.write(to:file.deletingLastPathComponent().appendingPathComponent(item["filename"] as! String))
    }
}
