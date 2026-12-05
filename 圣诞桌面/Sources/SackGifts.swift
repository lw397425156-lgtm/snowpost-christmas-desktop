import SpriteKit

/// The three parcels share a handful until the visitor opens its grip.
final class SackGifts: SKCropNode {
    static let duration:CGFloat=1.84
    private struct Parcel {
        let wrap: Int, shade: Int, ribbon: Int
        let offset: CGPoint, size: CGFloat, tilt: CGFloat, speed: CGVector
        let release: CGFloat
    }
    private static let parcels = [
        Parcel(wrap: 0xe6324e, shade: 0xa5143d, ribbon: 0xffdd75, offset: pt(-7,3),
               size: 18, tilt: 0.18, speed: CGVector(dx:-118,dy:-65), release: 1.17),
        Parcel(wrap: 0x238a67, shade: 0x0c654e, ribbon: 0xffd14c, offset: pt(1,10),
               size: 20, tilt: -0.08, speed: CGVector(dx:-22,dy:-92), release: 1.29),
        Parcel(wrap: 0x4e91cf, shade: 0x325e9d, ribbon: 0xffecdb, offset: pt(8,1),
               size: 17, tilt: -0.20, speed: CGVector(dx:72,dy:-74), release: 1.41)
    ]
    private static let textures = parcels.map { p in
        picture(32,32) {
            poly([pt(3,19),pt(21,16),pt(29,20),pt(29,7),pt(21,3),pt(3,6)],p.shade)
            poly([pt(3,19),pt(21,16),pt(21,3),pt(3,6)],p.wrap)
            poly([pt(1,21),pt(10,25),pt(31,22),pt(21,17)],p.wrap)
            poly([pt(1,21),pt(21,17),pt(31,22),pt(31,18),pt(21,14),pt(1,18)],p.shade)
            poly([pt(10,20),pt(19,24),pt(23,23),pt(14,19),pt(14,4),pt(10,5)],p.ribbon)
            for direction: CGFloat in [-1,1] {
                let loop=NSBezierPath()
                loop.move(to:pt(16,23))
                loop.curve(to:pt(16+7*direction,29),controlPoint1:pt(16+2*direction,28),controlPoint2:pt(16+5*direction,31))
                loop.curve(to:pt(16,23),controlPoint1:pt(16+10*direction,25),controlPoint2:pt(16+4*direction,23))
                tint(p.ribbon).setStroke();loop.lineWidth=1.8;loop.stroke()
            }
            oval(14,21.5,4,4,p.ribbon)
        }
    }

    private let aboveLip=SKSpriteNode(color:.white,size:CGSize(width:500,height:350))
    private let boxes = zip(parcels,textures).map { sprite($1,$0.size,$0.size) }
    private var released = 0
    override init() {
        super.init()
        aboveLip.anchorPoint=pt(0.5,0);maskNode=aboveLip
        for (index,box) in boxes.enumerated() {
            box.zPosition=0.01*CGFloat(index);addChild(box)
        }
        reset()
    }
    required init?(coder: NSCoder) { fatalError() }

    func reset() {
        released=0;isHidden=true
        for box in boxes { box.isHidden=true }
    }

    private func wrist(at t:CGFloat,sack:GiftSack)->CGPoint {
        let mouth=sack.mouth
        let inside=pt(mouth.x,mouth.y-9),high=pt(mouth.x-14,mouth.y+7)
        let thrown=pt(mouth.x-36,mouth.y-17)
        if t<0.35 {return between(sack.rightRim,inside,ease(t/0.35))}
        if t<0.86 {return between(inside,high,ease((t-0.35)/0.51))}
        let sweep=ease((t-0.86)/0.55)
        let p=between(high,thrown,sweep)
        return between(pt(p.x-8*arc(sweep),p.y),sack.rightRim,ease((t-1.43)/0.41))
    }

    func scatter(at t:CGFloat,from sack:GiftSack,into weather:WinterWeather,stage:CGSize)->CGPoint {
        let hand=wrist(at:t,sack:sack)
        guard released<boxes.count else {return hand}
        isHidden=t<0.35
        // The front edge of the opening hides the parcels while the hand dips in.
        // Once lifted clear, the handful can pass in front of the sack on the throw.
        aboveLip.position.y=blend(sack.lip.y,-175,ease((t-0.85)/0.12))
        for i in released..<boxes.count {
            let p=Self.parcels[i],box=boxes[i]
            // Sample the exact release pose even when the display skips a frame.
            let poseTime=min(t,p.release),grip=wrist(at:poseTime,sack:sack)
            let pull=ease((poseTime-0.35)/0.51)
            box.position=pt(grip.x+p.offset.x*pull,grip.y+p.offset.y*pull)
            box.setScale(0.76+0.24*pull);box.zRotation=p.tilt+0.22*ease((poseTime-0.86)/0.55)
            box.isHidden=false
            if t>=p.release {
                let origin=weather.convert(.zero,from:box)
                // Limit lateral travel on narrow displays so the box can be picked up below.
                let fallTime=max(0.2,sqrt(max(0,origin.y)/165)+0.20),inset=p.size/2+2
                let vx=min((stage.width-inset-origin.x)/fallTime,max((inset-origin.x)/fallTime,p.speed.dx))
                if let gift=weather.spawn(.present,origin,vx,p.speed.dy,p.size) {
                    let axis=weather.convert(pt(1,0),from:box)
                    gift.node.texture=box.texture
                    gift.node.zRotation=atan2(axis.y-origin.y,axis.x-origin.x)
                }
                box.isHidden=true;released+=1
            }
        }
        return hand
    }
}
