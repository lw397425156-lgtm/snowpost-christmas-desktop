import SpriteKit

@propertyWrapper
struct Saved<Value> {
    let key: String
    private var value: Value
    init(wrappedValue: Value, _ key: String) {
        self.key = key
        value = UserDefaults.standard.object(forKey:key) as? Value ?? wrappedValue
    }
    var wrappedValue: Value {
        get { value }
        set { value = newValue; UserDefaults.standard.set(newValue,forKey:key) }
    }
}

final class HolidaySettings {
    static let shared = HolidaySettings()
    @Saved("winter.intensity") var intensity: CGFloat = 0.57
    @Saved("winter.size") var size: CGFloat = 1
    @Saved("winter.wind") var wind: CGFloat = 0.12
    @Saved("winter.depth") var depth: CGFloat = 1
    @Saved("winter.roof") var roof: Bool = true
    @Saved("winter.dock") var dock: Bool = true
    @Saved("winter.garlandStyle") var garlandStyleIndex = 0
    var garlandStyle:GarlandStyle {GarlandStyle(rawValue:garlandStyleIndex) ?? .glass}
    @Saved("winter.charms") var charms = true
    @Saved("winter.lights") var lights: Bool = true
    // Full desktop clearing is opt-in, including upgrades from Dock-only patrols.
    @Saved("winter.timedFullPlow") var timedPlow = false
    @Saved("winter.autoGifts") var autoGifts: Bool = true
    @Saved("winter.shedOnMove") var shedOnMove: Bool = true
    @Saved("winter.rollGrowth") var rollGrowth: CGFloat = 1
    @Saved("winter.rolling") var rolling: Bool = true
    @Saved("winter.lampDiameter") var lampDiameter: CGFloat = 16
    @Saved("winter.lampSpacing") var lampSpacing: CGFloat = 34
    @Saved("winter.lampTempo") var lampTempo: CGFloat = 0.32
    @Saved("winter.palette") var palette: Int = 0
    @Saved("winter.plowSpeed") var plowSpeed: CGFloat = 1
    @Saved("winter.plowInterval") var plowInterval: CGFloat = 30
    @Saved("winter.sleighInterval") var sleighInterval: CGFloat = 30
    @Saved("winter.sleighLoop") var sleighLoop = true
    @Saved("winter.forest") var treeCount = 3
    @Saved("winter.buddies") var buddyCounts = [1,1,1,0,0]
    @Saved("winter.postShell") var postShell = 0
    @Saved("winter.postSpeed") var postSpeed: CGFloat = 1
    @Saved("winter.postLoop") var postLoop = true
    @Saved("winter.postInterval") var postInterval: CGFloat = 60
    @Saved("winter.fullScreenSnow") var fullScreenSnow = true
    @Saved("winter.dockShake") var dockShake = true
    static let intervals: [CGFloat] = [30,60,300,600,1800]
    var flightInterval: CGFloat {
        Self.intervals.min {abs($0-sleighInterval)<abs($1-sleighInterval)} ?? 30
    }
    @Saved("festivalSnowPostman") var snowPostman: Bool = true
    var classic:Bool {get{UserDefaults.standard.object(forKey:"festivalClassic") as? Bool ?? false}set{UserDefaults.standard.set(newValue,forKey:"festivalClassic")}}
}
struct RoofEdge {
    let id:UInt32
    let rect:CGRect
}
// Keep only exposed sections of window tops, in WindowServer front-to-back order.
func windowSurfaces(screen:NSScreen,windows:[[String:Any]]) -> (edges:[RoofEdge], frames:[UInt32:CGRect]) {
    let bounds=CGRect(origin:.zero,size:screen.frame.size)
    let top=NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY
    var blockers=[CGRect](),edges=[RoofEdge](),frames=[UInt32:CGRect]()
    for w in windows {
        guard w[kCGWindowLayer as String] as? Int == 0,
              (w[kCGWindowAlpha as String] as? Double ?? 1)>0.15,
              let info=w[kCGWindowBounds as String] as? NSDictionary,let b=CGRect(dictionaryRepresentation:info),
              let id=w[kCGWindowNumber as String] as? UInt32 else{continue}
        let frame=CGRect(x:b.minX-screen.frame.minX,y:top-b.maxY-screen.frame.minY,width:b.width,height:b.height)
        let r=frame.intersection(bounds)
        guard r.width>32,r.height>20 else{continue}
        var pieces=[r.minX...r.maxX];let y=r.maxY
        for other in blockers where other.minY<y+5 && other.maxY>y-3 {
            pieces=pieces.flatMap{part -> [ClosedRange<CGFloat>] in
                if other.maxX<=part.lowerBound || other.minX>=part.upperBound{return [part]}
                var keep=[ClosedRange<CGFloat>]();if other.minX>part.lowerBound{keep.append(part.lowerBound...other.minX)}
                if other.maxX<part.upperBound{keep.append(other.maxX...part.upperBound)};return keep
            }
        }
        let own=(w[kCGWindowOwnerPID as String] as? Int32)==ProcessInfo.processInfo.processIdentifier
        let titled=own && NSApp.windows.contains{$0.windowNumber==Int(id) && $0.styleMask.contains(.titled)}
        if (!own || titled),frame.width>80,frame.height>40 {
            frames[id]=frame
            guard frame.maxY<=bounds.maxY else {blockers.append(r);continue}
            for part in pieces where part.upperBound-part.lowerBound>21 {
                edges.append(RoofEdge(id:id,rect:CGRect(x:part.lowerBound+4,y:y,width:part.upperBound-part.lowerBound-8,height:1)))
            }
        }
        blockers.append(r)
    }
    return (edges,frames)
}

enum Debris {case clump,chip,packed,present}
final class Falling {
    let node:SKSpriteNode,kind:Debris
    var held=false
    var skid:CGFloat=0
    var v:CGVector,age:CGFloat=0,bounced=false,rest=false,support:CGFloat=0
    init(_ k:Debris,_ p:CGPoint,_ vx:CGFloat,_ vy:CGFloat,_ size:CGFloat){
        kind=k;node=sprite(k == .present ? Art.shared.gift:(k == .chip ? WinterArt.crumb:WinterArt.orb),size,size)
        node.position=p;v=CGVector(dx:vx,dy:vy)
    }
}
final class WinterWeather:SKNode {
    let cfg=HolidaySettings.shared
    private var pendants=[SKSpriteNode]()
    let ground=SKShapeNode(),roofs=SKShapeNode(),wire=SKShapeNode()
    var heights=[CGFloat](repeating:0,count:140),fallen=[Falling](),flakes=[SKSpriteNode](),bulbs=[SKSpriteNode]()
    var surfaces=[RoofEdge](),levels=[UInt32:CGFloat](),groundHits=0,fragments=0,giftCount=0
    var onWindowChange:((UInt32,CGRect,CGRect?)->Void)?
    private var previousFrames = [UInt32:CGRect]()
    private var clearedThrough = -1
    private var wishBounds=CGRect.zero
    private var viewSize=CGSize.zero,drawTime:CGFloat = -1
    private var stormUntil:CGFloat = -1,time:CGFloat=0
    override init(){super.init()
        for n in [ground,roofs,wire]{addChild(n)}
        ground.fillColor=tint(0xf5fafc);ground.strokeColor=tint(0xcbdfe8);ground.lineWidth=1
        roofs.fillColor=tint(0xfffcf5);roofs.strokeColor=tint(0xc2dce8);roofs.lineWidth=0.8
        wire.strokeColor=tint(0x295b3e,0.89);wire.lineWidth=1;wire.fillColor = .clear
        for i in 0..<135{let n=sprite(i%5==0 ? WinterArt.flake:WinterArt.orb,1,1);n.isHidden=true;flakes.append(n);addChild(n)}
    }
    required init?(coder:NSCoder){fatalError()}
    func index(_ x:CGFloat)->Int{min(heights.count-1,max(0,Int(x/max(1,viewSize.width)*CGFloat(heights.count-1))))}
    func floorY(_ x:CGFloat)->CGFloat {let depth=heights[index(x)];return depth+min(2,depth)}
    func mound(_ x:CGFloat,_ amount:CGFloat){
        let c=index(x)
        for i in max(0,c-3)...min(heights.count-1,c+3) where i>clearedThrough {
            heights[i]=max(heights[i],min(22*cfg.depth,heights[i]+amount*exp(-CGFloat((c-i)*(c-i))/3)))
        }
    }
    func scrapeGround(through blade:CGFloat)->CGFloat {
        guard blade>=0,viewSize.width>0 else {return 0}
        let last=index(blade)
        guard last>clearedThrough else {return 0}
        let pitch=viewSize.width/CGFloat(heights.count-1)
        var area:CGFloat=0
        for i in (clearedThrough+1)...last {
            area+=heights[i]*pitch
            heights[i]=0
        }
        clearedThrough=last
        return area
    }
    func finishGroundPass() {clearedThrough = -1}
    func depositSnow(_ area:CGFloat,at center:CGFloat,width:CGFloat) {
        guard area>0,viewSize.width>0 else{return}
        let pitch=viewSize.width/CGFloat(heights.count-1)
        let weights=heights.indices.map { i in
            let distance=abs(CGFloat(i)*pitch-center)/max(pitch,width/2)
            return pow(max(0,1-distance*distance),1.5)
        }
        let total=weights.reduce(0,+)
        guard total>0 else{return}
        for i in heights.indices {heights[i]+=area*weights[i]/(total*pitch)}
    }
    @discardableResult
    func spawn(_ k:Debris,_ p:CGPoint,_ vx:CGFloat,_ vy:CGFloat,_ size:CGFloat,skid:CGFloat=0)->Falling?{
        if fallen.count>=240 {
            if let i=fallen.firstIndex(where:{$0.kind == .chip || $0.kind == .clump || ($0.rest && !$0.held)}) {
                fallen.remove(at:i).node.removeFromParent()
            } else if k == .chip || k == .clump {return nil}
        }
        let f=Falling(k,p,vx,vy,size);f.skid=skid;fallen.append(f);addChild(f.node);f.node.zPosition=k == .packed ? 3:2
        if k == .present{giftCount+=1}
        return f
    }
    func openGift(_ gift:Falling) {
        guard gift.kind == .present, let i=fallen.firstIndex(where:{$0 === gift}) else{return}
        let point=gift.node.position
        fallen.remove(at:i);gift.node.removeFromParent()
        for i in 0..<14 {
            let confetti=SKSpriteNode(color:tint([0xffc83d,0xf6244b,0x16be79,0x77ceff][i%4]),size:CGSize(width:4,height:7))
            let angle=CGFloat(i)*2 * .pi/14
            confetti.position=point;confetti.zPosition=8;addChild(confetti)
            let drift=SKAction.moveBy(x:cos(angle)*CGFloat.random(in:19...45),y:12+sin(angle)*26,duration:0.34)
            drift.timingMode = .easeOut
            confetti.run(.sequence([drift,.group([.moveBy(x:cos(angle)*7,y:-18,duration:0.48),.rotate(byAngle:2,duration:0.48),.fadeOut(withDuration:0.48)]),.removeFromParent()]))
        }
        let card=GiftWishCard(wish:GiftWishes.shared.draw(),availableWidth:wishBounds.width)
        card.show(near:point,inside:wishBounds,on:self)
    }
    func burst(_ p:CGPoint,count:Int=12){
        for _ in 0..<count{spawn(.clump,p,CGFloat.random(in:-67...44),CGFloat.random(in:7...75),CGFloat.random(in:4...9))}
    }
    func shatter(_ point:CGPoint,radius:CGFloat,drift:CGFloat=0) {
        let count=min(28,max(7,Int(radius*0.82)))
        for i in 0..<count {
            let angle=CGFloat(i)*2 * .pi/CGFloat(count)
            let dust=i.isMultiple(of:3)
            let offset=CGFloat.random(in:0.15...0.80)*radius
            let speed=CGFloat.random(in:38...100)+radius
            spawn(.chip,pt(point.x+cos(angle)*offset,point.y+sin(angle)*offset),
                  cos(angle)*speed+drift*0.25,CGFloat.random(in:22...60)+abs(sin(angle))*speed,
                  dust ? CGFloat.random(in:2...4):min(12,max(4,radius*CGFloat.random(in:0.17...0.37))))
            fragments+=1
        }
    }
    func blizzard(){stormUntil=time+7}
    func shake(_ id:UInt32?=nil){
        shed(surfaces.filter { id == nil || id == $0.id })
    }
    private func shed(_ edges:[RoofEdge],drift:CGFloat=0) {
        guard cfg.roof else {return}
        for e in edges {
            let depth=levels[e.id] ?? 0;guard depth>0.09 else{continue}
            let count=min(60,max(2,Int(e.rect.width/13*depth*cfg.depth)))
            for i in 0..<count{let x=e.rect.minX+e.rect.width*(CGFloat(i)+0.5)/CGFloat(count);spawn(.clump,pt(x,e.rect.minY+3),drift+CGFloat.random(in:-28...28),.random(in:-8...9),.random(in:4...9),skid:0.15)}
        }
        for e in edges {levels[e.id]=0}
    }
    static func slipSpeed(_ old:CGRect,_ new:CGRect?)->CGFloat {
        let dx=(new?.minX ?? old.minX)-old.minX
        return abs(dx)<1 ? 48:max(-108,min(108,-dx*4))
    }
    func tick(_ size:CGSize,terrain:Terrain,dt:CGFloat,t:CGFloat,fade:CGFloat){
        time=t;alpha=fade;let first=viewSize != size;viewSize=size
        let bottom=(terrain.dock?.maxY ?? 0)+8
        wishBounds=CGRect(x:8,y:bottom,width:max(1,size.width-16),height:max(1,size.height-terrain.menuInset-8-bottom))
        if previousFrames != terrain.windowFrames {
            for (id,old) in previousFrames where terrain.windowFrames[id] != old {
                let new=terrain.windowFrames[id]
                if cfg.shedOnMove {
                    shed(surfaces.filter{$0.id==id},drift:Self.slipSpeed(old,new))
                }
                onWindowChange?(id,old,new)
            }
            previousFrames = terrain.windowFrames
        }
        surfaces=terrain.edges
        let ids=Set(surfaces.map(\.id));levels=levels.filter{ids.contains($0.key) || previousFrames[$0.key] != nil}
        for id in ids{levels[id]=min(1,(levels[id] ?? (first ? 0.55:0.14))+dt*(t<stormUntil ? 0.4:0.055*cfg.intensity))}
        if first && drawTime<0 {for i in heights.indices{heights[i]=2+2*abs(sin(CGFloat(i)*0.13))}}
        // Tall banks settle between repeated deliveries from the plow.
        let settlingHeight=50*max(0.75,cfg.depth)
        for i in heights.indices where heights[i]>settlingHeight {
            heights[i]-=(heights[i]-settlingHeight)*(1-exp(-dt/17))
        }
        let storm=t<stormUntil,n=Int((storm ? 1:cfg.intensity)*CGFloat(flakes.count))
        for (i,f) in flakes.enumerated(){
            if i>=n{f.isHidden=true;continue}
            let k=CGFloat(i),large=i%5==0
            if f.isHidden||first{f.position=pt(.random(in:0...size.width),.random(in:0...size.height));f.isHidden=false}
            let d=(large ? 13+CGFloat(i%11):1.8+CGFloat(i%4))*cfg.size
            f.size=CGSize(width:d,height:d);f.alpha=large ? 0.65:0.76
            let old=f.position;f.position.x+=(cfg.wind*(storm ? 115:60)+13*sin(t*0.7+k))*dt
            f.position.y-=(large ? 25+CGFloat(i%13):43+CGFloat(i%22))*dt*(storm ? 2:1)
            if large{f.zRotation=0.19*t+k}
            if f.position.x < -14{f.position.x=size.width+10}else if f.position.x>size.width+14{f.position.x = -10}
            let p=f.position
            let onRoof=cfg.roof && surfaces.contains{p.x >= $0.rect.minX && p.x <= $0.rect.maxX && old.y >= $0.rect.minY && p.y <= $0.rect.minY}
            let onDock=cfg.dock && (terrain.dock.map{p.x >= $0.minX && p.x <= $0.maxX && old.y >= $0.maxY && p.y <= $0.maxY} ?? false)
            if p.y<=floorY(p.x)||onRoof||onDock{
                if !onRoof && !onDock{mound(p.x,large ? 0.32:0.12)}
                f.position=pt(.random(in:0...size.width),size.height+8)
            }
        }
        var children=[(CGPoint,CGFloat)](),impacts=[(CGPoint,CGFloat,CGFloat)]()
        fallen.removeAll{f in
            if f.held {return false}
            f.age+=dt;let n=f.node
            if f.rest{
                let dockTop=(cfg.dock ? terrain.dock:nil).flatMap{n.position.x >= $0.minX && n.position.x <= $0.maxX ? $0.maxY:nil}
                let roofStillThere=cfg.roof && surfaces.contains{n.position.x >= $0.rect.minX && n.position.x <= $0.rect.maxX && abs($0.rect.minY-f.support)<10}
                if f.support>24 && !roofStillThere && abs(f.support-(dockTop ?? -100))>5{f.rest=false}
                else{n.alpha=min(1,max(0,19-f.age));if f.age<19{return false};n.removeFromParent();return true}
            }
            let lastY=n.position.y
            if f.skid>0 {f.skid=max(0,f.skid-dt)}else{f.v.dy-=330*dt}
            n.position.x+=f.v.dx*dt;n.position.y+=f.v.dy*dt
            if f.kind == .packed || f.kind == .clump {
                let r=n.size.width/2
                n.position.x=min(max(r,n.position.x),max(r,size.width-r))
                n.zRotation-=f.v.dx*dt/max(1,r)
            } else if f.kind == .chip {n.zRotation+=f.v.dx*dt*0.05}
            if f.kind == .present{n.zRotation+=dt*(f.bounced ? 0.8:2.3)}
            let x=n.position.x,r=n.size.height/2
            var y=floorY(x)
            if f.kind == .present, cfg.dock,let d=terrain.dock,x>=d.minX,x<=d.maxX,lastY-r>=d.maxY-1 {y=max(y,d.maxY+3)}
            if f.kind == .present && cfg.roof {
                for e in surfaces where x>=e.rect.minX && x<=e.rect.maxX && lastY-r>=e.rect.minY-1 {y=max(y,e.rect.minY+3)}
            }
            if n.position.y-r<=y && f.v.dy<0 {
                n.position.y=y+r
                if f.kind == .present{
                    if !f.bounced{f.v.dy=min(65,-f.v.dy*0.20);f.v.dx*=0.3;f.bounced=true}
                    else{f.rest=true;f.support=y;n.zRotation*=0.25};return false
                }
                groundHits+=1;mound(x,f.kind == .clump ? 0.65:0.12)
                if f.kind == .packed {impacts.append((n.position,r,f.v.dx))}
                else if f.kind == .clump{children.append((n.position,r))}
                else if !f.bounced{f.v.dy=CGFloat.random(in:15...43);f.v.dx*=0.6;f.bounced=true;return false}
                n.removeFromParent();return true
            }
            if f.age>22 || x < -60 || x>size.width+60{n.removeFromParent();return true};return false
        }
        for (p,r,drift) in impacts {shatter(p,radius:r,drift:drift)}
        for (p,r) in children{for _ in 0..<3{fragments+=1;spawn(.chip,p,.random(in:-45...45),.random(in:25...64),max(2,r*0.74))}}
        if t-drawTime>0.075 || first{drawSurface(size,terrain:terrain,t:t);drawTime=t}
    }
    private func drawSurface(_ size:CGSize,terrain:Terrain,t:CGFloat){
        let groundPath=CGMutablePath()
        let pitch=size.width/CGFloat(heights.count-1)
        var drawing=false
        for i in heights.indices {
            let x=CGFloat(i)*pitch, depth=heights[i]
            if depth>0.05 {
                if !drawing {groundPath.move(to:pt(max(0,x-pitch),0));drawing=true}
                groundPath.addLine(to:pt(x,depth+min(2,depth)))
            }
            if drawing && (depth<=0.05 || i==heights.count-1) {
                groundPath.addLine(to:pt(x,0));groundPath.closeSubpath();drawing=false
            }
        }
        ground.path=groundPath
        let rp=CGMutablePath(),line=CGMutablePath();var b=0,usedPendants=0
        let style=cfg.garlandStyle
        wire.strokeColor=tint(style.cord);wire.lineWidth=style == .bows ? 3:1.3
        func garland(_ left:CGFloat,_ right:CGFloat,_ y:CGFloat,_ spacing:CGFloat){
            let span=right-left
            guard span>12 else {return}
            let count=max(1,Int(span/spacing))
            let palette = style.textures(palette:cfg.palette)
            for i in 0...count {
                let u=CGFloat(i)/CGFloat(count), x=left+u*span
                let yy=y-3.5*abs(sin(u * .pi * CGFloat(max(1,count/5))))
                if i==0 {line.move(to:pt(x,yy))} else {line.addLine(to:pt(x,yy))}
                // Keep both end fittings inside this exposed segment.
                if b == bulbs.count {let lamp=SKSpriteNode();addChild(lamp);bulbs.append(lamp)}
                let lamp=bulbs[b];b+=1
                let diameter=style.diameter(at:i,large:cfg.lampDiameter)
                let pin=pt(min(right-diameter/2,max(left+diameter/2,x)),yy)
                let frame=GlassLights.frame(diameter:diameter,at:pin)
                lamp.texture=palette[i%palette.count]
                lamp.size=frame.size
                lamp.position=pt(frame.midX,frame.midY)
                lamp.alpha=cfg.lampTempo==0 ? 1:GlassLights.brightness(phase:t*cfg.lampTempo*2 * .pi,at:i)
                lamp.isHidden=false
                if cfg.charms,i<count,span/CGFloat(count)>=22,let kind=GarlandCharms.kind(inGap:i) {
                    let next=CGFloat(i+1)/CGFloat(count)
                    let nextY=y-3.5*abs(sin(next * .pi * CGFloat(max(1,count/5))))
                    let gap=span/CGFloat(count)
                    let box=GarlandCharms.frame(at:pt(x+gap/2,(yy+nextY)/2),diameter:cfg.lampDiameter,spacing:gap)
                    if usedPendants==pendants.count {
                        let charm=SKSpriteNode();charm.anchorPoint=pt(0.5,1)
                        addChild(charm);pendants.append(charm)
                    }
                    let charm=pendants[usedPendants];usedPendants+=1
                    charm.texture=GarlandCharms.textures[kind];charm.size=box.size
                    charm.position=pt(box.midX,box.maxY);charm.isHidden=false
                    charm.zRotation=0.055*sin(t*1.6+CGFloat(i))
                }
            }
        }
        if cfg.lights{garland(5,size.width-5,size.height-(terrain.menuInset+2),cfg.lampSpacing)}
        for s in surfaces {
            let r=s.rect,d=(levels[s.id] ?? 0)*cfg.depth
            if cfg.roof{rp.move(to:pt(r.minX,r.minY-0.7));for i in 0...42{let u=CGFloat(i)/42;rp.addLine(to:pt(r.minX+r.width*u,r.minY+(4.7+2.6*sin(u*23)+1.1*cos(u*47))*d))};rp.addLine(to:pt(r.maxX,r.minY-0.7));rp.closeSubpath()}
            if cfg.lights{garland(r.minX+4,r.maxX-4,r.minY-1,cfg.lampSpacing)}
        }
        for charm in pendants.dropFirst(usedPendants){charm.isHidden=true}
        for i in b..<bulbs.count{bulbs[i].isHidden=true};roofs.path=rp;wire.path=line
    }
}
