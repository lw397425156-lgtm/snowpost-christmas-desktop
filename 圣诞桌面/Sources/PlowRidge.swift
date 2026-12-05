import SpriteKit

/// Side view of the windrow. The steep face touches the blade on the right.
final class PlowRidge:SKNode {
    private let bank=SKShapeNode(),fold=SKShapeNode(),ripple=SKShapeNode()
    private(set) var area:CGFloat=0
    var breadth:CGFloat {5+1.75*sqrt(area)}
    override init(){
        super.init()
        for node in [bank,fold,ripple]{addChild(node);node.lineJoin = .round;node.lineCap = .round}
        bank.fillColor=tint(0xf9fcff);bank.strokeColor=tint(0xc6dce8);bank.lineWidth=0.8
        fold.fillColor=tint(0xcadfe9);fold.strokeColor = .clear
        ripple.fillColor = .clear;ripple.strokeColor=tint(0xdcebf2);ripple.lineWidth=1.15
        isHidden=true
    }
    required init?(coder:NSCoder){fatalError()}
    func display(area:CGFloat,at blade:CGPoint) {
        position=blade;isHidden=area<1
        guard self.area != area else{return}
        self.area=area
        guard !isHidden else{return}
        let w=breadth,h=min(40,2+0.46*sqrt(area))
        func p(_ x:CGFloat,_ y:CGFloat)->CGPoint {pt(-w*x,h*y)}
        let snow=CGMutablePath()
        snow.move(to:p(1,0))
        snow.addQuadCurve(to:p(0.69,0.32),control:p(0.83,0.07))
        snow.addQuadCurve(to:p(0.45,0.57),control:p(0.55,0.58))
        snow.addQuadCurve(to:p(0.19,0.98),control:p(0.31,0.92))
        snow.addQuadCurve(to:p(0.055,0.85),control:p(0.11,1.08))
        snow.addQuadCurve(to:p(0,0.06),control:p(-0.005,0.57))
        snow.addQuadCurve(to:p(1,0),control:p(0.47,-0.08));snow.closeSubpath();bank.path=snow
        let shadow=CGMutablePath()
        shadow.move(to:p(0.96,0));shadow.addQuadCurve(to:p(0.53,0.12),control:p(0.75,0.04))
        shadow.addQuadCurve(to:p(0.23,0.33),control:p(0.37,0.11));shadow.addQuadCurve(to:p(0.04,0.47),control:p(0.15,0.5))
        shadow.addLine(to:p(0,0.02));shadow.closeSubpath();fold.path=shadow
        let seam=CGMutablePath()
        seam.move(to:p(0.66,0.21));seam.addQuadCurve(to:p(0.33,0.45),control:p(0.51,0.39))
        seam.move(to:p(0.29,0.63));seam.addQuadCurve(to:p(0.11,0.79),control:p(0.20,0.83));ripple.path=seam
    }
}
