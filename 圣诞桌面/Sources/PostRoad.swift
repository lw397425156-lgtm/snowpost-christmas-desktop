import SpriteKit

/// Each axle follows the same road across the current screen's bottom Dock.
struct PostRoad:Equatable {
    let width:CGFloat
    let dock:CGRect?
    private let ground:CGFloat=3
    private var ramp:CGFloat {min(max(96,(dock?.maxY ?? 0)*2.8),width*0.19)}
    private var margin:CGFloat {min(65,width*0.08)}
    private var climbEnd:CGFloat {
        guard let dock else {return 0}
        return min(max(dock.minX,margin+ramp),max(dock.minX,dock.midX-Van.halfWheelbase))
    }
    private var descentStart:CGFloat {
        guard let dock else {return width}
        return max(min(dock.maxX,width-margin-ramp),min(dock.maxX,dock.midX+Van.halfWheelbase))
    }
    private var climbStart:CGFloat {climbEnd-ramp}
    private var descentEnd:CGFloat {descentStart+ramp}

    var stopX:CGFloat {
        guard let dock else {return width*0.48}
        let lo=climbEnd+Van.halfWheelbase,hi=descentStart-Van.halfWheelbase
        return lo<=hi ? min(hi,max(lo,width*0.48)):dock.midX
    }
    private func surface(_ x:CGFloat)->CGFloat {
        guard let dock else {return ground}
        let up=ease((x-climbStart)/max(1,climbEnd-climbStart))
        let down=ease((x-descentStart)/max(1,descentEnd-descentStart))
        return ground+(dock.maxY+1)*up*(1-down)
    }
    fileprivate func rampSpan(atExit:Bool)->ClosedRange<CGFloat> {
        atExit ? descentStart...descentEnd:climbStart...climbEnd
    }
    fileprivate func rampPath(_ span:ClosedRange<CGFloat>)->CGPath {
        let path=CGMutablePath()
        let left=span.lowerBound,right=span.upperBound,w=right-left
        let low=surface(left),high=surface(right)
        path.move(to:pt(left,0));path.addLine(to:pt(left,low))
        path.addCurve(to:pt(right,high),control1:pt(left+w/3,low),control2:pt(right-w/3,high))
        path.addLine(to:pt(right,0));path.closeSubpath()
        return path
    }
    func pose(at x:CGFloat)->(height:CGFloat,pitch:CGFloat) {
        let half=Van.halfWheelbase
        let rear=surface(x-half),front=surface(x+half)
        let pitch=atan2(front-rear,2*half)
        return ((rear+front)/2+11*(1-cos(pitch)),pitch)
    }
}

// Show the packed snow beneath the wheels only while the van uses that approach.
final class PostRamps:SKNode {
    private let slopes=[SKShapeNode(),SKShapeNode()]
    private var lastRoad:PostRoad?
    override init() {
        super.init()
        for slope in slopes {
            slope.fillColor=tint(0xe0edf2);slope.strokeColor=tint(0xf8fcff)
            slope.lineWidth=1;slope.lineJoin = .round;addChild(slope)
        }
    }
    required init?(coder:NSCoder){fatalError()}
    func follow(_ van:Van,on road:PostRoad) {
        isHidden=van.isHidden || road.dock==nil
        guard !isHidden else {return}
        for (i,slope) in slopes.enumerated() {
            let span=road.rampSpan(atExit:i==1)
            if road != lastRoad {slope.path=road.rampPath(span)}
            let distance=max(0,span.lowerBound-van.position.x,van.position.x-span.upperBound)
            slope.alpha=1-ease((distance-Van.halfWheelbase)/56)
            slope.isHidden=slope.alpha==0
        }
        lastRoad=road
    }
}
