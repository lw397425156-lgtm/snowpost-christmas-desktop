import SpriteKit
import AppKit

enum Pose:String,CaseIterable { case idle,run,stride,bite,glare,chew,swaggerPlant }
enum DragonOutfit:String,CaseIterable {
    case penguin, cat, dog, deer
    case ropeSanta = "rope-santa"
    case snowCourier = "snow-courier", snowHead = "snow-head"
    var key:String { "outfit."+rawValue }
    var name:String {
        switch self {
        case .penguin: return "企鹅"
        case .cat: return "围巾猫"
        case .dog: return "邮局小狗"
        case .deer: return "驯鹿"
        case .snowCourier: return "雪人邮差"
        case .ropeSanta: return "悬绳圣诞奶龙"
        case .snowHead: return "堆好的雪人"
        }
    }
}
struct ClimbingSkin {
    static let files=["rope-rig","rope-head-front","rope-head-side","rope-core","rope-coat","rope-sack"]
    let torso:SKTexture,front:SKTexture,profile:SKTexture,core:SKTexture?,coat:SKTexture?,sack:SKTexture?
    init?(load:(String)->SKTexture?) {
        guard let torso=load(Self.files[0]),let front=load(Self.files[1]),let profile=load(Self.files[2]) else{return nil}
        self.torso=torso;self.front=front;self.profile=profile;core=load(Self.files[3])
        coat=load(Self.files[4]);sack=load(Self.files[5])
    }
}
struct Skin {
    let images:[Pose:SKTexture]
    let driver:SKTexture?
    let santaSeat:SKTexture?
    let puzzled:SKTexture?
    let climbing:ClimbingSkin?
    private var outfits = [DragonOutfit:SKTexture]()
    let dressed:Bool
    init(texture:SKTexture,dressed:Bool=false,puzzled:SKTexture?=nil,climbing:ClimbingSkin?=nil) {
        images=Dictionary(uniqueKeysWithValues:Pose.allCases.map{($0,texture)})
        driver=nil;santaSeat=nil;self.puzzled=puzzled;self.climbing=climbing;self.dressed=dressed
    }
    func wearing(_ outfit:DragonOutfit)->Skin {
        guard let texture=outfits[outfit] else{return self}
        return Skin(texture:texture,dressed:true,puzzled:outfit == .ropeSanta ? puzzled:nil,climbing:outfit == .ropeSanta ? climbing:nil)
    }
    init?(url:URL){
        var dir:ObjCBool=false
        guard FileManager.default.fileExists(atPath:url.path,isDirectory:&dir) else {return nil}
        let idleURL=dir.boolValue ? url.appendingPathComponent("idle.png"):url
        func load(_ u:URL)->SKTexture? {
            guard FileManager.default.fileExists(atPath:u.path),let source=CGImageSourceCreateWithURL(u as CFURL,nil),
                  let cg=CGImageSourceCreateThumbnailAtIndex(source,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:500] as CFDictionary) else{return nil}
            let t=SKTexture(cgImage:cg);t.filteringMode = .linear;return t
        }
        guard let base=load(idleURL) else{return nil}
        dressed=false
        if dir.boolValue {
            for outfit in DragonOutfit.allCases {
                outfits[outfit]=load(url.appendingPathComponent(outfit.rawValue+".png"))
            }
        }
        var frames=[Pose:SKTexture]();for p in Pose.allCases {
            frames[p]=(dir.boolValue && p != .idle ? load(url.appendingPathComponent(p.rawValue+".png")):nil) ?? base
        };images=frames;driver=dir.boolValue ? load(url.appendingPathComponent("drive.png")):nil
        climbing=dir.boolValue ? ClimbingSkin {load(url.appendingPathComponent($0+".png"))}:nil
        puzzled=dir.boolValue ? load(url.appendingPathComponent("rope-puzzled.png")):nil
        santaSeat=dir.boolValue ? load(url.appendingPathComponent("santa-seated.png")):nil
    }
}
struct Acting {
    var pose:Pose = .idle
    var stretch:CGFloat=1,lean:CGFloat=0,step:CGFloat=0,walk:CGFloat=0,reach:CGFloat=0,facing:CGFloat=1
}
final class Puppet:SKNode {
    let costume:Costume, height:CGFloat
    var skin:Skin
    let rig=SKNode(),body=SKSpriteNode(),hat:SKSpriteNode,bag:SKSpriteNode
    private var lastLean:CGFloat=0,hatAngle:CGFloat=0,hatVelocity:CGFloat=0,oldStretch:CGFloat=1,hatLift:CGFloat=0
    init(_ role:Costume,height:CGFloat,skin:Skin){
        costume=role;self.height=height;self.skin=skin
        hat=sprite(Art.shared.hats[role]!,height*0.49,height*0.28)
        bag=sprite(Art.shared.satchel,height*0.24,height*0.22)
        super.init();body.anchorPoint=pt(0.5,0)
        addChild(rig);rig.addChild(body);rig.addChild(hat);hat.zPosition=3
        if role == .post { rig.addChild(bag);bag.zPosition=2 }
    }
    required init?(coder:NSCoder){fatalError()}
    func act(_ a:Acting,_ time:CGFloat,_ dt:CGFloat){
        let tex=skin.images[a.pose]!,size=tex.size()
        let h=height*(a.pose == .run ? 0.85:a.pose == .stride ? 0.87:a.pose == .bite ? 0.88:1)
        let w=min(h*1.55,h*size.width/max(1,size.height))
        hat.isHidden=skin.dressed;bag.isHidden=skin.dressed
        body.texture=tex;body.size=CGSize(width:w,height:h)
        let breath=sin(time*2.35+height)*0.009,sy=max(0.7,a.stretch+breath),sx=1/sqrt(sy)
        rig.xScale=a.facing*sx;rig.yScale=sy;rig.zRotation=a.lean*a.facing
        // Change the silhouette locally: the supporting sole stays down while hips, chest and head overlap.
        var grid=[SIMD2<Float>]()
        for row in 0...5 {for col in 0...4{
            let u=CGFloat(col)/4,v=CGFloat(row)/5
            let legs=(1-ease(v/0.31)),legPhase=a.step+(col<2 ? 0:.pi)
            let shift=sin(legPhase)*legs*a.walk*0.13
            let lift=max(0,cos(legPhase))*legs*a.walk*0.082
            let belly=sin(v * .pi)*sin(time*2.4+0.4)*0.013
            let arm=sin(v * .pi)*ease((u-0.46)/0.5)*a.reach
            grid.append(SIMD2(Float(u+shift+(u-0.5)*belly+arm*0.14),Float(v+lift+arm*0.042)))
        }}
        body.warpGeometry=SKWarpGeometryGrid(columns:4,rows:5,destinationPositions:grid)
        let delta=max(0.001,min(0.04,dt))
        hatVelocity += (-18*(a.lean-lastLean) - hatAngle*115*delta)
        hatVelocity *= exp(-9*delta);hatAngle+=hatVelocity*delta
        hatLift=max(0,hatLift-42*delta)+max(0,oldStretch-a.stretch)*height*0.65
        oldStretch=a.stretch;lastLean=a.lean
        let front:CGFloat = a.pose == .bite ? 0.17:a.pose == .run ? 0.21:a.pose == .stride ? 0.13:0.02
        hat.position=pt(w*front,h*0.97+min(8,hatLift));hat.zRotation=hatAngle
        bag.position=pt(-w*0.28,h*0.40);bag.zRotation=hatAngle*0.8
    }
}
final class Van:SKNode {
    static let halfWheelbase:CGFloat=46
    let wheels:[SKSpriteNode],chassis:SKSpriteNode
    let door:SKShapeNode
    let cabFront=sprite(Art.cabFront,142,81),driverMask=SKCropNode(),driver=SKSpriteNode()
    private let steering=SKShapeNode(ellipseOf:CGSize(width:7,height:14))
    private var croppedFrom:SKTexture?
    override init(){
        chassis=sprite(Art.shared.truck,142,79);chassis.anchorPoint=pt(0.5,0)
        wheels=[sprite(Art.shared.wheel,22,22),sprite(Art.shared.wheel,22,22)]
        door=SKShapeNode(rectOf:CGSize(width:29,height:16),cornerRadius:3)
        super.init();addChild(chassis)
        for (i,w) in wheels.enumerated(){w.position=pt(i==0 ? -Self.halfWheelbase:Self.halfWheelbase,11);w.zPosition=1;addChild(w)}

        let path=CGMutablePath()
        path.addLines(between:Art.sideWindow.map{pt($0.x-chassis.size.width/2,$0.y)})
        path.closeSubpath()
        let aperture=SKShapeNode(path:path);aperture.fillColor = .white;aperture.strokeColor = .clear
        driverMask.maskNode=aperture;addChild(driverMask);driverMask.zPosition=0.2
        let seat=sprite(Art.seat,34,27);seat.position=pt(21,29);driverMask.addChild(seat)
        driver.anchorPoint=pt(0.5,0);driverMask.addChild(driver);driver.zPosition=0.1
        steering.strokeColor=tint(0x254341);steering.fillColor = .clear;steering.lineWidth=2
        steering.zRotation = -0.4;steering.position=pt(40,40);steering.zPosition=0.2;driverMask.addChild(steering)
        cabFront.anchorPoint=pt(0.5,0);addChild(cabFront);cabFront.zPosition=1.37
        door.fillColor=tint(0x088a53);door.strokeColor=tint(0x045837);door.lineWidth=1
        door.position=pt(29,28);door.zPosition=1.4;addChild(door)
    }
    required init?(coder:NSCoder){fatalError()}
    func showDriver(_ skin:Skin,standing:CGFloat,time:CGFloat) {
        driverMask.alpha=1-ease((standing-0.26)/0.49)
        driverMask.isHidden=driverMask.alpha==0
        guard !driverMask.isHidden else {return}
        if let tex=skin.driver {
            croppedFrom=nil;driver.texture=tex
            let h:CGFloat=45+2*standing
            driver.size=CGSize(width:min(42,h*tex.size().width/tex.size().height),height:h)
            driver.position=pt(25+standing*10,21+standing*12+0.5*sin(time*4))
        } else if let base=skin.images[.idle] {
            if croppedFrom !== base {
                croppedFrom=base;driver.texture=SKTexture(rect:CGRect(x:0,y:0.36,width:1,height:0.64),in:base)
            }
            driver.size=CGSize(width:31,height:33);driver.position=pt(25+standing*9,32+standing*8)
        }
        steering.isHidden=skin.driver != nil;driver.zRotation=0.026*sin(time*3.3)
    }
    func roll(_ distance:CGFloat,pitch:CGFloat,open:CGFloat){
        for w in wheels{w.zRotation = -distance/11}
        zRotation=pitch;door.xScale=max(0.1,1-open*0.78);door.position.x=29-open*12
    }
}
