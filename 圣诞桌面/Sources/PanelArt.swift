import AppKit
import SpriteKit

final class FlippedPanel: NSView {
    override var isFlipped: Bool { true }
}

// The panel uses the same glass artwork as the desktop scene.
final class GarlandSample: NSView {
    private let settings = HolidaySettings.shared
    private var phase: CGFloat = 0
    func tick() {
        phase += 0.1 * settings.lampTempo * 2 * .pi
        needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) {
        let bg = NSBezierPath(roundedRect:bounds,xRadius:9,yRadius:9)
        NSGradient(colors:[tint(0x083e31),tint(0x126044)])?.draw(in:bg,angle:0)
        bg.addClip()
        for i in 0..<32 {
            tint(0xe9e3c2,i%3 == 0 ? 0.27:0.12).setFill()
            NSBezierPath(ovalIn:NSRect(x:CGFloat((i*47+7)%281),y:CGFloat((i*23+3)%65),width:1.5,height:1.5)).fill()
        }
        guard settings.lights else{return}
        let count = max(2,Int(bounds.width/settings.lampSpacing))
        func point(_ u:CGFloat)->CGPoint {
            pt(8+(bounds.width-16)*u,bounds.height-11-7*abs(sin(u * .pi * 2)))
        }
        let path=NSBezierPath(); path.move(to:point(0))
        for i in 1...64 {path.line(to:point(CGFloat(i)/64))}
        let style=settings.garlandStyle
        tint(style.cord).setStroke();path.lineWidth=style == .bows ? 3:1.3;path.stroke()
        let lamps=style.images(palette:settings.palette)
        for i in 0...count {
            let pin=point(CGFloat(i)/CGFloat(count))
            if settings.charms,i<count,let kind=GarlandCharms.kind(inGap:i) {
                let next=point(CGFloat(i+1)/CGFloat(count))
                let box=GarlandCharms.frame(at:between(pin,next,0.5),diameter:settings.lampDiameter,spacing:next.x-pin.x)
                GarlandCharms.images[kind].draw(in:box)
            }
            let frame=GlassLights.frame(diameter:style.diameter(at:i,large:settings.lampDiameter),at:pin)
            lamps[i%lamps.count].draw(in:frame,from:.zero,operation:.sourceOver,
                fraction:settings.lampTempo==0 ? 1:GlassLights.brightness(phase:phase,at:i))
        }
    }
}

final class PostalHeader: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let w=bounds.width,h=bounds.height
        NSGradient(colors:[tint(0x123c33),tint(0x17654a),tint(0x0d483d)])?.draw(in:bounds,angle:14)
        // A fir swag strung between two brass hooks, clear of the title and start button.
        let left=w*0.43,right=w*0.78
        func pin(_ u:CGFloat)->CGPoint {pt(blend(left,right,u),h+5-19*arc(u))}
        let wire=NSBezierPath();wire.move(to:pin(0))
        for i in 1...70 {wire.line(to:pin(CGFloat(i)/70))}
        wire.lineWidth=2.2;tint(0xc99a55).setStroke();wire.stroke()
        for i in 0...52 {
            let u=CGFloat(i)/52,p=pin(u)
            let d:CGFloat=i<26 ? 1:-1
            for j in 0..<3 {
                let shift=CGFloat(j)*4
                poly([p,pt(p.x+15*d,p.y-5-shift),pt(p.x+8*d,p.y-2-shift)], [0x25714d,0x31815b,0x47925c][(i+j)%3])
            }
            if i%8==3 {oval(p.x,p.y-8,5,5,0xe23944);oval(p.x+3,p.y-5,4,4,0xf55046)}
        }
        for (u,kind,len) in [(0.17,0,18.0),(0.36,5,10.0),(0.53,1,20.0),(0.73,2,13.0),(0.90,5,10.0)] {
            let p=pin(u),size:CGFloat=kind==1 ? 28:22
            poly([p,pt(p.x,p.y-len)],0xd7b05e,stroke:0.9)
            GarlandCharms.images[kind].draw(in:CGRect(x:p.x-size*0.38,y:p.y-len-size,width:size*0.76,height:size))
        }
        for i in 0..<23 {
            let x=w*0.36+CGFloat((i*53)%310),y=10+CGFloat((i*37)%55)
            if i%5==0 {poly([pt(x-2,y),pt(x,y+0.8),pt(x+0.3,y+3.1),pt(x+1,y+0.5),pt(x+3,y),pt(x+1,y-0.7),pt(x,y-3),pt(x-0.6,y-0.7)],0xdbbd71)}
            else {oval(x,y,1.8,1.8,0x83a38a)}
        }
        // Airmail edging along the bottom of the pine-green fascia.
        tint(0xf4dfa5).setFill();NSRect(x:0,y:0,width:w,height:4).fill()
        for i in stride(from:-8,to:Int(w)+9,by:17) {
            let x=CGFloat(i);poly([pt(x,0),pt(x+7,0),pt(x+11,4),pt(x+4,4)],0xac3041)
        }

    }
}


final class WorkshopShortcut:NSButton {
    var ribbon=tint(0x29694f)
    override var intrinsicContentSize:NSSize {NSSize(width:148,height:29)}
    override func draw(_ dirtyRect:NSRect) {
        let inset=bounds.insetBy(dx:1,dy:1)
        let outline=NSBezierPath(roundedRect:inset,xRadius:7,yRadius:7)
        (isHighlighted ? ribbon.blended(withFraction:0.25,of:.black)!:ribbon).setFill();outline.fill()
        tint(0xf6ce83,isEnabled ? 0.60:0.16).setStroke();outline.lineWidth=0.8;outline.stroke()
        let ink=tint(0xfff7de,isEnabled ? 1:0.52),text=title as NSString
        let attrs:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:13,weight:.semibold),.foregroundColor:ink]
        let sz=text.size(withAttributes:attrs),x=(bounds.width-sz.width-20)/2
        if let icon=image?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors:[ink])){
            icon.draw(in:NSRect(x:x,y:(bounds.height-14)/2,width:14,height:14),from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
        }
        text.draw(at:pt(x+20,(bounds.height-sz.height)/2),withAttributes:attrs)
        if window?.firstResponder === self {
            ink.setStroke();NSBezierPath(roundedRect:inset.insetBy(dx:2,dy:2),xRadius:5,yRadius:5).stroke()
        }
    }
}

final class PostalButton: NSButton {
    override var intrinsicContentSize: NSSize { NSSize(width:110,height:35) }
    override func draw(_ dirtyRect:NSRect) {
        (isEnabled ? (isHighlighted ? tint(0xf4ad25):tint(0xffce4c)):tint(0xb8b9a6)).setFill()
        NSBezierPath(roundedRect:bounds.insetBy(dx:1,dy:1),xRadius:12,yRadius:12).fill()
        let attributes:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:14,weight:.bold),.foregroundColor:tint(0x28443a)]
        let text=title as NSString, size=text.size(withAttributes:attributes)
        text.draw(at:pt((bounds.width-size.width)/2,(bounds.height-size.height)/2),withAttributes:attributes)
        if window?.firstResponder === self {
            tint(0xf7f4df).setStroke()
            NSBezierPath(roundedRect:bounds.insetBy(dx:2,dy:2),xRadius:11,yRadius:11).stroke()
        }
    }
}
