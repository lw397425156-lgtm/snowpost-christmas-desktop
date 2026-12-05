import AppKit
import SpriteKit

enum GlassLights {
    static let names = ["冬青邮戳", "橘皮可可", "极光来信", "莓果集市"]
    // The first and third colours are the large globes. The smaller bulbs act as accents.
    static let colors = [
        [0xff173c, 0xffc32b, 0x00d264, 0xffdc54],
        [0xff620e, 0xffd35c, 0xbb4022, 0xffb460],
        [0x008de3, 0x86ffd0, 0x8653ff, 0x49e7bf],
        [0xf42265, 0xffce48, 0xb938b6, 0xff9349]
    ]
    private static let canvas = CGSize(width:72,height:72)
    private static let coreDiameter: CGFloat = 32

    static func diameter(at index:Int, large:CGFloat)->CGFloat {
        large * (index.isMultiple(of:2) ? 1:0.56)
    }

    // Artwork includes the halo. Align its brass fitting with the cord in both renderers.
    static func frame(diameter:CGFloat,at pin:CGPoint)->CGRect {
        let scale = diameter/coreDiameter
        return CGRect(x:pin.x-36*scale,y:pin.y-56*scale,width:canvas.width*scale,height:canvas.height*scale)
    }
    static func brightness(phase:CGFloat,at index:Int)->CGFloat {
        0.92 + 0.08*cos(phase + CGFloat(index)*0.8)
    }

    static let images = colors.map { $0.map { hex in
        NSImage(size:canvas,flipped:false) { _ in
            let glass = tint(hex)
            let shade = glass.blended(withFraction:0.35,of:.black) ?? glass
            let highlight = glass.blended(withFraction:0.38,of:.white) ?? glass
            let center=pt(36,33)
            NSGradient(colors:[glass.withAlphaComponent(0.96),glass.withAlphaComponent(0.55),glass.withAlphaComponent(0.13),glass.withAlphaComponent(0)])?
                .draw(fromCenter:center,radius:7,toCenter:center,radius:32,options:[])
            let globe=NSBezierPath(ovalIn:CGRect(x:20,y:17,width:32,height:32))
            NSGraphicsContext.saveGraphicsState()
            globe.addClip()
            NSGradient(colors:[highlight,glass,glass,shade])?
                .draw(fromCenter:pt(31,38),radius:1,toCenter:center,radius:17,options:[.drawsBeforeStartingLocation,.drawsAfterEndingLocation])
            NSGraphicsContext.restoreGraphicsState()
            shade.withAlphaComponent(0.75).setStroke();globe.lineWidth=0.9;globe.stroke()
            rect(31,48,10,5,1.5,0xc18b28);rect(32,51,8,2,0.8,0xffdc77);rect(34,53,4,3,0.7,0x51644b)
            NSColor.white.withAlphaComponent(0.93).setFill()
            NSBezierPath(ovalIn:CGRect(x:25,y:38,width:7.5,height:3.8)).fill()
            highlight.setFill();NSBezierPath(ovalIn:CGRect(x:40,y:21,width:4,height:1.8)).fill()
            return true
        }
    } }
    static let textures = images.map { $0.map { SKTexture(image:$0) } }
}
