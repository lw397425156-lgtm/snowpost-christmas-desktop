import SpriteKit

/// The knot is the pivot: the hand can carry the sack while its mouth widens independently.
final class GiftSack: SKSpriteNode {
    static let preparation:CGFloat = 1.95
    private static let knot=pt(0.29,0.65)
    private static let back=pt(-46,-25),lap=pt(-3,-57)
    private(set) var opening:CGFloat = -1

    init() {
        super.init(texture:nil,color:.clear,size:CGSize(width:45,height:46))
        xScale = -1
        pose(at:-1,inFront:false)
    }
    required init?(coder:NSCoder){fatalError()}

    private func cloth(_ x:CGFloat,_ y:CGFloat)->CGPoint {
        let pinch=(1-opening)*ease((y-0.48)/0.34)
        let width=1-0.72*pinch
        return pt(0.50+(x-0.50)*width,y-max(0,y-0.67)*0.78*(1-opening))
    }
    private func setOpening(_ value:CGFloat) {
        guard opening != value else{return}
        opening=value
        let columns=10,rows=18
        var points=[SIMD2<Float>]()
        for j in 0...rows {for i in 0...columns {
            let p=cloth(CGFloat(i)/CGFloat(columns),CGFloat(j)/CGFloat(rows))
            points.append(SIMD2(Float(p.x),Float(p.y)))
        }}
        anchorPoint=cloth(Self.knot.x,Self.knot.y)
        warpGeometry=SKWarpGeometryGrid(columns:columns,rows:rows,destinationPositions:points)
    }

    /// Character-local positions sampled from the same fabric mesh as the artwork.
    func fabricPoint(_ x:CGFloat,_ y:CGFloat)->CGPoint {
        let p=cloth(x,y)
        let local=pt((p.x-anchorPoint.x)*size.width,(p.y-anchorPoint.y)*size.height)
        return parent.map{convert(local,to:$0)} ?? position
    }
    var mouth:CGPoint {fabricPoint(0.50,0.88)}
    var lip:CGPoint {fabricPoint(0.50,0.79)}
    var rightRim:CGPoint {fabricPoint(0.81,0.81)}
    var leftRim:CGPoint {fabricPoint(0.17,0.81)}

    func pose(at time:CGFloat,inFront:Bool) {
        let lift=inFront ? 1:ease((time-0.06)/0.30)
        let sweep=inFront ? 1:ease((time-0.36)/0.87)
        let raised=between(Self.back,pt(-53,-17),lift)
        let outside=pt(-65,-41)
        position=between(between(raised,outside,sweep),between(outside,Self.lap,sweep),sweep)
        zRotation=blend(0.19,-0.05,sweep)+0.27*arc(sweep)
        zPosition=sweep<0.24 ? -0.32:0.38
        setOpening(inFront ? 1:ease((time-1.38)/0.53))
    }
}
