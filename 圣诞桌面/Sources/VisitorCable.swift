import SpriteKit

/// Both the visitor's grip and the fittings sample this same hanging curve.
final class VisitorCable:SKShapeNode {
    private let lamps=(0..<13).map{_ in SKSpriteNode()}
    override init(){
        super.init()
        fillColor = .clear;lineWidth=2.2;lineCap = .round
        lamps.forEach(addChild)
    }
    required init?(coder:NSCoder){fatalError()}
    // Stop on the descending side: the line continues down through the feet.
    static let stop:CGFloat=0.23
    static func point(_ u:CGFloat,size:CGSize,reveal:CGFloat,sway:CGFloat)->CGPoint {
        let center=size.width*0.78,half=min(size.width*0.13,150)
        let top=size.height+118,depth=(size.height*0.25+82)/(4*stop*(1-stop))
        let curve=4*u*(1-u)
        return pt(center+(2*u-1)*half+sway*curve,top-depth*reveal*curve)
    }
    func draw(in size:CGSize,reveal:CGFloat,sway:CGFloat,time:CGFloat) {
        isHidden=reveal<=0
        guard !isHidden else{return}
        func point(_ u:CGFloat)->CGPoint{Self.point(u,size:size,reveal:reveal,sway:sway)}
        let cfg=HolidaySettings.shared,style=cfg.garlandStyle
        strokeColor=tint(style.cord);let curve=CGMutablePath();curve.move(to:point(0))
        curve.addQuadCurve(to:point(1),control:pt(2*point(0.5).x-size.width*0.78,2*point(0.5).y-point(0).y))
        path=curve
        let textures=style.textures(palette:cfg.palette)
        for (i,node) in lamps.enumerated(){
            let u=CGFloat(i+1)/CGFloat(lamps.count+1),pin=point(u)
            let d=style.diameter(at:i,large:cfg.lampDiameter*0.77)
            let box=GlassLights.frame(diameter:d,at:pin)
            node.texture=textures[i%textures.count];node.size=box.size;node.position=pt(box.midX,box.midY)
            node.alpha=cfg.lampTempo>0 ? GlassLights.brightness(phase:time*cfg.lampTempo*2 * .pi,at:i):1
            node.isHidden = !cfg.lights
        }
    }
}
