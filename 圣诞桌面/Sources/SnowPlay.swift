import SpriteKit

final class SnowPlay:SKNode {
    let balls:[SKSpriteNode],face=SKSpriteNode()
    static let breakRadius:CGFloat=16
    let packing=SnowPacking()
    weak var weather:WinterWeather?
    private var roofOwners=[Int:UInt32]()
    private var stackRoof:UInt32?
    private var readyAt=[CGFloat](repeating:0,count:4)
    private var rollingOn:SnowSupport?
    let postman:SnowPostman
    private var lastTime: CGFloat = 0
    var friendHop: CGFloat = 0
    var radii:[CGFloat]=[13,10,8]
    let roller = sprite(WinterArt.orb, 22, 22)
    private(set) var rollerRadius: CGFloat = 11
    private var rollerOffset: CGFloat = 0.81

    private var lastPointer: CGPoint?
    private var gripOffset = CGPoint.zero
    private var rotations = [CGFloat](repeating:0,count:4)
    var stack=[Int](),dragging:Int?,placed=[CGPoint?](repeating:nil,count:3),anchor:CGPoint?,spawnTime:CGFloat=0
    var terrain:Terrain?,lane:CGRect = .zero
    init(skin:Skin){
        postman=SnowPostman(skin:skin.wearing(.snowCourier))
        balls=radii.map{sprite(WinterArt.orb,$0*2,$0*2)};super.init()
        addChild(packing);packing.zPosition=2;addChild(postman);addChild(roller);for n in balls{addChild(n)};addChild(face)
        setHead(skin.wearing(.snowHead))
        face.anchorPoint=pt(0.5,0);face.zPosition=1
        face.isHidden=true
    }
    func setHead(_ skin:Skin) {
        let texture=skin.images[.idle]!
        face.texture=texture
        face.size=CGSize(width:25*texture.size().width/texture.size().height,height:25)
    }
    required init?(coder:NSCoder){fatalError()}
    func support(_ p:CGPoint)->CGFloat{
        if HolidaySettings.shared.roof,let t=terrain,let e=t.edges.filter({p.x >= $0.rect.minX && p.x <= $0.rect.maxX && abs(p.y-$0.rect.minY)<65}).min(by:{abs($0.rect.minY-p.y)<abs($1.rect.minY-p.y)}){return e.rect.minY+4}
        return lane.contains(pt(p.x,lane.midY)) ? lane.maxY+5:(weather?.floorY(p.x) ?? 5)
    }
    func assemble(_ i:Int, automatic:Bool = false){
        guard !stack.contains(i),lastTime>=readyAt[i] else{return}
        if !automatic {postman.pause(until:lastTime+12)}
        balls[i].zRotation=0
        if stack.isEmpty && anchor == nil {anchor=placed[i] ?? pt(lane.minX+lane.width*0.18,lane.maxY)}
        if stack.isEmpty {stackRoof=roofOwners[i]}
        roofOwners[i]=nil;stack.append(i);stack.sort{radii[$0] == radii[$1] ? $0<$1:radii[$0]>radii[$1]};placed[i]=nil
        balls[i].run(.sequence([.scale(to:1.12,duration:0.09),.scale(to:1,duration:0.15)]))
    }
    func scatter(_ t:CGFloat){
        postman.pause(until:t+8)
        let x=anchor?.x ?? lane.midX,y=anchor?.y ?? lane.maxY
        for i in balls.indices{let xx=x+CGFloat(i-1)*38;placed[i]=pt(xx,support(pt(xx,y)));roofOwners[i]=stackRoof}
        stack=[];anchor=nil;stackRoof=nil;spawnTime=t;face.isHidden=true
    }
    func grab(_ i:Int, _ pointer:CGPoint) {
        postman.pause(until:lastTime+12)
        let node = i == 3 ? roller : balls[i]
        gripOffset = pt(node.position.x-pointer.x,node.position.y-pointer.y)
        lastPointer = pointer
        rollingOn=packing.surface(at:node.position,radius:i==3 ? rollerRadius:radii[i])?.0
    }
    func resetRoller() {
        rollerRadius = 11
        rotations[3] = 0
        roller.size = CGSize(width:22,height:22)
    }
    private func retire(_ i:Int) {
        readyAt[i]=lastTime+1.25
        if dragging==i {dragging=nil;lastPointer=nil}
        if i==3 {resetRoller();roller.isHidden=true;return}
        stack.removeAll{$0==i};placed[i]=nil;roofOwners[i]=nil
        radii[i]=[13,10,8][i];rotations[i]=0
        balls[i].size=CGSize(width:radii[i]*2,height:radii[i]*2);balls[i].isHidden=true
        if stack.isEmpty {anchor=nil;stackRoof=nil}
    }
    func cancelGestures() {
        if let i=dragging,let p=lastPointer {drag(i,p,end:true)}
        lastPointer=nil;rollingOn=nil;packing.cancelGestures()
    }
    func clickBall(_ i:Int) {
        guard lastTime>=readyAt[i] else{return}
        let r=i==3 ? rollerRadius:radii[i]
        if r>=Self.breakRadius {
            let at=i==3 ? roller.position:balls[i].position
            weather?.shatter(at,radius:r);retire(i)
            postman.pause(until:lastTime+5)
        } else if i==3 {resetRoller()} else {assemble(i)}
        lastPointer=nil;rollingOn=nil
    }
    func clickSnowman(at p:CGPoint){
        let large=stack.first{radii[$0]>=Self.breakRadius && hypot(p.x-balls[$0].position.x,p.y-balls[$0].position.y)<=radii[$0]}
        scatter(lastTime)
        if let i=large {clickBall(i)}
    }
    func windowChanged(_ id:UInt32,_ old:CGRect,_ new:CGRect?) {
        packing.windowChanged(id,old,new)
        let attached=balls.indices.filter{roofOwners[$0]==id || (stackRoof==id && stack.contains($0))}
        if let new,weather?.cfg.shedOnMove==false {
            let delta=pt(new.minX-old.minX,new.maxY-old.maxY)
            for i in attached {if let p=placed[i]{placed[i]=pt(p.x+delta.x,p.y+delta.y)}}
            if stackRoof==id,let p=anchor {anchor=pt(p.x+delta.x,p.y+delta.y)}
            return
        }
        for i in attached {
            weather?.spawn(.packed,balls[i].position,WinterWeather.slipSpeed(old,new),-3,radii[i]*2,skid:0.23)
            retire(i)
        }
    }
    func drag(_ i:Int,_ p:CGPoint,end:Bool){
        guard lastTime>=readyAt[i],lastPointer != nil else{return}
        postman.pause(until:lastTime+12)
        let node=i==3 ? roller:balls[i]
        let radius=i==3 ? rollerRadius:radii[i]
        let center=pt(p.x+gripOffset.x,p.y+gripOffset.y)
        var surface=packing.surface(at:center,radius:radius)
        // A hidden or side-mounted Dock still has the original desktop play lane.
        if surface==nil,terrain?.dock==nil,lane.minX<=center.x,center.x<=lane.maxX,abs(center.y-radius-lane.maxY-5)<15 {surface=(.ground,lane.maxY+5)}
        if let (base,y)=surface {
            let dx=center.x-node.position.x
            let grown=base==rollingOn ? packing.roll(on:base,from:node.position.x,to:center.x,radius:radius):radius
            if i==3 {rollerRadius=grown}else{radii[i]=grown}
            rotations[i]-=dx/grown;node.zRotation=rotations[i]
            node.size=CGSize(width:2*grown,height:2*grown)
            node.position=pt(center.x,y+grown);gripOffset.y+=grown-radius
            if i != 3,case let .window(id)=base {roofOwners[i]=id}else{roofOwners[i]=nil}
        } else {node.position=center;roofOwners[i]=nil}
        rollingOn=surface?.0;lastPointer=p
        if !end {
            dragging=i;stack.removeAll{$0==i}
            if stack.isEmpty {anchor=nil;stackRoof=nil}
            return
        }
        lastPointer=nil;gripOffset = .zero;dragging=nil
        if i==3 {
            if surface?.0 == .dock || (terrain?.dock==nil && surface?.0 == .ground && lane.minX<=center.x && center.x<=lane.maxX) {
                rollerOffset=clamp((center.x-lane.minX)/max(1,lane.width))
            } else {
                if let base=surface?.0 {packing.add(at:node.position,radius:rollerRadius,on:base)}
                else {weather?.spawn(.packed,node.position,0,-8,rollerRadius*2)}
                retire(i)
            }
            return
        }
        let p = node.position
        dragging=nil
        if let a=anchor,abs(p.x-a.x)<38 && abs(p.y-a.y)<100{assemble(i);return}
        if let j=balls.indices.first(where:{$0 != i && lastTime>=readyAt[$0] && hypot(p.x-balls[$0].position.x,p.y-balls[$0].position.y)<38}){
            if stack.isEmpty {
                stackRoof=roofOwners[j];anchor = pt(balls[j].position.x,support(balls[j].position))
                stack = [j];roofOwners[j]=nil
                placed[j] = nil
                balls[j].zRotation = 0
            }
            assemble(i)
        }else{
            let y=surface?.1 ?? support(p)
            placed[i]=pt(p.x,y)
            if roofOwners[i]==nil,let edge=terrain?.edges.first(where:{$0.rect.minX<=p.x && p.x<=$0.rect.maxX && abs(y-$0.rect.minY)<6}) {roofOwners[i]=edge.id}
        }
    }
    func update(_ t:CGFloat,_ terrain:Terrain,_ lane:CGRect,targets:Targets?){
        self.terrain=terrain;self.lane=lane
        let dt = min(0.06, max(0, t-lastTime))
        lastTime = t
        roller.isHidden = !HolidaySettings.shared.rolling || t<readyAt[3]
        if dragging != 3 {roller.position = pt(lane.minX+rollerOffset*lane.width,lane.maxY+5+rollerRadius)}
        roller.zRotation = rotations[3]
        let hitRadius=rollerRadius+2
        targets?.place(.roller,roller.isHidden ? nil:CGRect(x:roller.position.x-hitRadius,y:roller.position.y-hitRadius,width:2*hitRadius,height:2*hitRadius))
        let spawnX = lane.minX + lane.width*0.18
        for i in balls.indices where !stack.contains(i) && dragging != i {
            let margin = min(radii[i],lane.width/2)
            let x = min(lane.maxX-margin,max(lane.minX+margin,spawnX+CGFloat(i-1)*33))
            let base = placed[i] ?? pt(x,lane.maxY)
            balls[i].zRotation = rotations[i]
            balls[i].position = pt(base.x,support(base)+radii[i]+(placed[i] != nil ? arc((t-spawnTime)/0.52)*23:0))
        }
        friendHop = 0
        if HolidaySettings.shared.snowPostman {
            postman.isHidden = false
            postman.update(self,time:t,dt:dt)
        } else if !postman.isHidden {
            postman.isHidden = true
            postman.pause(until:t)
        }
        let home = anchor ?? pt(spawnX,lane.maxY)
        var height = support(home) + friendHop
        for i in stack {
            height += radii[i]
            balls[i].position = pt(home.x,height)
            height += radii[i]-2
        }
        face.isHidden=stack.count<3
        for i in balls.indices {balls[i].isHidden = t<readyAt[i] || (!face.isHidden && i==stack.last) || (roofOwners[i].map { id in !terrain.edges.contains{$0.id==id && $0.rect.minX<=balls[i].position.x && balls[i].position.x<=$0.rect.maxX} } ?? false)}
        if let head=stack.last {
            face.position=pt(balls[head].position.x,balls[head].position.y-radii[head])
            face.setScale(radii[head]/8)
        }
        for i in balls.indices{let pos=balls[i].position,r=radii[i];targets?.place(Hit.balls[i],face.isHidden && !balls[i].isHidden ? CGRect(x:pos.x-r-3,y:pos.y-r-3,width:2*r+6,height:2*r+6):nil)}
        targets?.place(.snowman,face.isHidden ? nil:CGRect(x:home.x-(radii.max()!+4),y:support(home),width:(radii.max()!+4)*2,height:height-support(home)+17*face.yScale))
    }
}
