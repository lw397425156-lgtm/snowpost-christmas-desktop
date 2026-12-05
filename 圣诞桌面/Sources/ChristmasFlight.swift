import SpriteKit

final class Reindeer: SKNode {
    let legs = (0..<4).map { _ in sprite(Art.shared.leg,18,19) }
    private let body=sprite(Art.shared.deer,66,57)
    private var custom:Puppet?
    override init() {
        super.init();addChild(body)
        for (i,leg) in legs.enumerated() {
            leg.anchorPoint=pt(0.5,1);leg.position=pt(i<2 ? -11:10,-9)
            leg.zPosition=i.isMultiple(of:2) ? -1:1
            addChild(leg)
        }
    }
    required init?(coder:NSCoder){fatalError()}
    func setSkin(_ skin:Skin?) {
        body.isHidden=skin != nil
        for leg in legs {leg.isHidden=body.isHidden}
        if let skin {
            if let custom {custom.skin=skin}
            else {
                let actor=Puppet(.elf,height:54,skin:skin)
                actor.position.y = -24;addChild(actor);custom=actor
            }
        } else {custom?.removeFromParent();custom=nil}
    }
    func stride(_ beat:CGFloat,_ time:CGFloat,_ dt:CGFloat) {
        if let custom {
            custom.act(Acting(step:beat,walk:1),time,dt)
            return
        }
        for (i,leg) in legs.enumerated(){leg.zRotation=0.72*sin(beat+CGFloat(i)*1.57)}
    }
}

final class Sleigh: SKNode {
    let rider=SKSpriteNode()
    private let bundledRider:SKTexture
    let team=(0..<4).map{_ in Reindeer()}
    let scouts:[Puppet], cord=SKShapeNode(),harness=SKShapeNode()
    private var wearsSantaCoat=true
    private let grips=[SKShapeNode(),SKShapeNode()]
    private var tossStart:CGFloat = -10
    func toss(at t:CGFloat){tossStart=t}
    init(skin:Skin) {
        bundledRider=skin.santaSeat ?? skin.driver ?? skin.images[.idle]!
        scouts=[Puppet(.elf,height:30,skin:skin),Puppet(.elf,height:31,skin:skin)]
        super.init()
        let sack=sprite(Art.shared.gift,33,38);sack.position=pt(-57,16);addChild(sack)
        setRider(nil)
        rider.anchorPoint=pt(0.5,0);rider.zPosition=2;addChild(rider)
        let rail=sprite(Art.shared.sled,115,39);rail.position=pt(-14,8);rail.zPosition=3;addChild(rail)
        for (i,deer) in team.enumerated(){deer.setScale(i.isMultiple(of:2) ? 0.82:0.96);deer.zPosition=i.isMultiple(of:2) ? 0:2;addChild(deer)}
        for line in [cord,harness]{line.strokeColor=tint(0xffc958);line.lineWidth=1.65;line.fillColor = .clear;addChild(line)}
        harness.zPosition=1;cord.zPosition=1
        for (i,elf) in scouts.enumerated() {
            elf.zPosition=2;addChild(elf)
            let arm=grips[i]
            let sleeve=CGMutablePath();sleeve.move(to:pt(6,16));sleeve.addQuadCurve(to:pt(15,27),control:pt(13,17))
            arm.path=sleeve;arm.strokeColor=tint(0xffb524);arm.lineWidth=4.8;arm.lineCap = .round;arm.zPosition=4
            let hand=SKShapeNode(circleOfRadius:2.8);hand.strokeColor=tint(0x067342);hand.fillColor=tint(0x199452);hand.position=pt(15,27)
            arm.addChild(hand);elf.addChild(arm)
        }
    }
    required init?(coder:NSCoder){fatalError()}
    func setRider(_ skin:Skin?) {
        wearsSantaCoat=skin == nil || skin?.santaSeat != nil
        if let skin, skin.santaSeat == nil, let idle=skin.images[.idle] {
            rider.texture=skin.driver ?? SKTexture(rect:CGRect(x:0,y:0.30,width:1,height:0.70),in:idle)
            rider.size=CGSize(width:48,height:39)
        } else {
            let texture=skin?.santaSeat ?? bundledRider
            rider.texture=texture
            rider.size=CGSize(width:72*texture.size().width/texture.size().height,height:72)
        }
        rider.warpGeometry=nil
    }
    func fly(_ t:CGFloat,_ dt:CGFloat){
        let beat=t*6.1
        let gesture=wearsSantaCoat ? arc((t-tossStart)/0.65):0
        rider.position=pt(-20,(wearsSantaCoat ? 3:13)+1.3*sin(beat*0.5))
        rider.zRotation=0.035*gesture
        if gesture>0 {
            // Lift the free paw and its sleeve locally while the other paw holds the reins.
            var points=[SIMD2<Float>]()
            for row in 0...6 { for col in 0...5 {
                let x=CGFloat(col)/5,y=CGFloat(row)/6
                let weight=exp(-pow((x-0.23)/0.21,2)-pow((y-0.32)/0.13,2))*gesture
                points.append(SIMD2(Float(x-0.08*weight),Float(y+0.13*weight)))
            }}
            rider.warpGeometry=SKWarpGeometryGrid(columns:5,rows:6,destinationPositions:points)
        } else if rider.warpGeometry != nil {rider.warpGeometry=nil}
        let grip=rider.convert(pt(rider.size.width*0.38,rider.size.height*0.51),to:self)
        let reins=CGMutablePath()
        for (i,deer) in team.enumerated(){
            let front=i%2==1,phase=beat+CGFloat(i)*1.42
            deer.position=pt(77+CGFloat(i/2)*77+(front ? 22:0),24+CGFloat(i/2)*5+(front ? -8:13)+sin(phase)*3.8)
            deer.stride(phase,t,dt)
            let hitch=pt(deer.position.x+9,deer.position.y+1)
            let start=i<2 ? grip:pt(team[i-2].position.x+12,team[i-2].position.y)
            reins.move(to:start);reins.addQuadCurve(to:hitch,control:pt((start.x+hitch.x)/2,min(start.y,hitch.y)-7))
        }
        harness.path=reins
        let tug=sin(t*2.4), swing=sin(t*2.1+0.5)
        scouts[0].position=pt(-86+tug*4,6+3*cos(t*2.4))
        let slip=t.truncatingRemainder(dividingBy:4.8)
        let drop=ease((slip-1.1)/0.32)*(1-ease((slip-1.8)/0.82))
        scouts[1].position=pt(-123+swing*9-4*drop,-20+4*abs(swing)-16*drop)
        let rope=CGMutablePath();var hand=pt(-55,22)
        for (i,elf) in scouts.enumerated(){
            elf.zRotation=i==0 ? 0.18*tug:-0.28+0.30*swing
            elf.act(Acting(pose:i==0 ? .stride:.idle,stretch:1,lean:0.09,step:beat+CGFloat(i),walk:0.44,reach:0.8),t,dt)
            let grip=grips[i].convert(pt(15,27),to:self)
            rope.move(to:hand);rope.addQuadCurve(to:grip,control:pt((hand.x+grip.x)/2,min(hand.y,grip.y)-4));hand=grip
        }
        cord.path=rope
    }
}
