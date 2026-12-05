import SpriteKit

enum SnowSupport:Hashable {case window(UInt32),dock,ground}

private struct LedgeKey:Hashable {let window:UInt32,section:Int}
private final class SnowLedge {
    var rect:CGRect = .zero
    var start:CGPoint?
    weak var seed:PackedBall?
}

final class PackedBall:SKSpriteNode {
    var radius:CGFloat
    var support:SnowSupport?
    var lastPointer:CGPoint?
    var offset=CGPoint.zero
    init(radius:CGFloat,support:SnowSupport?) {
        self.radius=radius;self.support=support
        super.init(texture:WinterArt.orb,color:.clear,size:CGSize(width:radius*2,height:radius*2))
    }
    required init?(coder:NSCoder){fatalError()}
}

/// Snow pressed directly out of an exposed window ledge. Ledges are keyed by
/// WindowServer id so overlapping or reordered windows cannot exchange balls.
final class SnowPacking:SKNode {
    private var ledges=[LedgeKey:SnowLedge]()
    private(set) var packed=[PackedBall]()
    private weak var weather:WinterWeather?
    private var terrain:Terrain?
    private var size=CGSize.zero
    private weak var groundSeed:PackedBall?
    private var nextSeed:CGFloat=0,time:CGFloat=0
    var onDockRoll:((CGFloat,CGFloat,CGFloat)->Void)?

    func surface(at center:CGPoint,radius:CGFloat)->(SnowSupport,CGFloat)? {
        guard let terrain,let weather else{return nil}
        let bottom=center.y-radius,tolerance=max(14,radius*0.75+7)
        if weather.cfg.roof,let edge=terrain.edges.filter({$0.rect.minX<=center.x && center.x<=$0.rect.maxX && abs(bottom-$0.rect.minY-3)<tolerance}).min(by:{abs(bottom-$0.rect.minY)<abs(bottom-$1.rect.minY)}) {
            return (.window(edge.id),edge.rect.minY+3)
        }
        if let dock=terrain.dock,center.x>=dock.minX,center.x<=dock.maxX,abs(bottom-dock.maxY-5)<tolerance {
            return (.dock,dock.maxY+5)
        }
        let floor=weather.floorY(center.x)
        return bottom<=floor+tolerance ? (.ground,floor):nil
    }

    @discardableResult func add(at point:CGPoint,radius:CGFloat,on support:SnowSupport?)->PackedBall {
        let ball=PackedBall(radius:radius,support:support)
        ball.position=point;addChild(ball);packed.append(ball)
        return ball
    }
    func roll(on support:SnowSupport,from x:CGFloat,to next:CGFloat,radius:CGFloat)->CGFloat {
        guard let weather,weather.cfg.rolling else{return radius}
        let distance=abs(next-x)
        if case .dock=support {onDockRoll?(x,next,radius*0.55)}
        var gain=distance*0.052*weather.cfg.rollGrowth
        if case let .window(id)=support {
            let length=max(24,terrain?.windowFrames[id]?.width ?? 300)
            let snow=weather.levels[id] ?? 0
            gain=min(gain,snow*length*0.35)
            weather.levels[id]=max(0,snow-gain/(length*0.35))
        }
        return min(40,radius+gain)
    }
    private func remove(_ ball:PackedBall) {
        if ball===groundSeed {groundSeed=nil;nextSeed=time+1.25}
        ball.removeFromParent();packed.removeAll{$0===ball};ball.lastPointer=nil
    }
    func windowChanged(_ id:UInt32,_ old:CGRect,_ new:CGRect?) {
        for (key,ledge) in ledges where key.window==id {ledge.start=nil;ledge.seed=nil}
        for ball in packed where ball.support == .window(id) {
            if let new,weather?.cfg.shedOnMove==false {
                ball.position.x+=new.minX-old.minX;ball.position.y+=new.maxY-old.maxY
                continue
            }
            weather?.spawn(.packed,ball.position,WinterWeather.slipSpeed(old,new),-3,2*ball.radius,skid:0.23)
            remove(ball)
        }
    }
    private func drag(_ ball:PackedBall,to pointer:CGPoint,end:Bool) {
        guard ball.parent===self,let previous=ball.lastPointer else{return}
        let r=ball.radius
        let center=pt(min(max(r,pointer.x+ball.offset.x),max(r,size.width-r)),pointer.y+ball.offset.y)
        if let (support,base)=surface(at:center,radius:r) {
            let dx=center.x-ball.position.x
            if support==ball.support {
                ball.radius=roll(on:support,from:ball.position.x,to:center.x,radius:r)
                ball.zRotation-=dx/ball.radius
            }
            ball.support=support;ball.position=pt(center.x,base+ball.radius)
            ball.offset.y+=ball.radius-r
        } else {
            ball.support=nil;ball.position=center
        }
        ball.size=CGSize(width:ball.radius*2,height:ball.radius*2)
        ball.lastPointer=end ? nil:pointer
        if end && ball.support==nil {
            weather?.spawn(.packed,ball.position,max(-80,min(80,(pointer.x-previous.x)*5)),-8,2*ball.radius)
            remove(ball)
        }
    }
    func cancelGestures() {
        for ledge in ledges.values {ledge.start=nil;ledge.seed=nil}
        for ball in packed where ball.lastPointer != nil {
            ball.lastPointer=nil
            if ball.support==nil {weather?.spawn(.packed,ball.position,0,-8,2*ball.radius);remove(ball)}
        }
    }
    private func registerEdges(_ targets:Targets?,_ weather:WinterWeather,_ terrain:Terrain) {
        var seen=Set<LedgeKey>(),sections=[UInt32:Int]()
        for edge in terrain.edges where weather.cfg.roof {
            let key=LedgeKey(window:edge.id,section:sections[edge.id,default:0]);sections[edge.id,default:0]+=1
            let patch=ledges[key] ?? SnowLedge()
            guard patch.start != nil || (weather.levels[edge.id] ?? 0)>0.10 else{continue}
            seen.insert(key);ledges[key]=patch;patch.rect=edge.rect
            // Keep the draggable strip above the title bar so the window itself can still move.
            let band=CGRect(x:edge.rect.minX,y:edge.rect.minY+1,width:edge.rect.width,height:7)
            targets?.object(patch,rect:band,click:{[weak weather] in
                patch.start=nil;patch.seed=nil;weather?.shake(edge.id)
            },grab:{ p in patch.start=p;patch.seed=nil },drag:{[weak self] p,end in
                guard let self,let start=patch.start,weather.cfg.rolling else{patch.start=nil;return}
                if patch.seed==nil,abs(p.x-start.x)>=2 {
                    let ball=self.add(at:pt(start.x,patch.rect.minY+8),radius:5,on:.window(edge.id))
                    ball.lastPointer=start;ball.offset=pt(0,ball.position.y-start.y);patch.seed=ball
                }
                if let ball=patch.seed {self.drag(ball,to:p,end:end)}
                if end {patch.start=nil;patch.seed=nil}
            })
        }
        for key in ledges.keys.filter({!seen.contains($0)}) {
            ledges[key]?.seed?.lastPointer=nil;ledges.removeValue(forKey:key)
        }
    }
    func update(terrain:Terrain,size:CGSize,time:CGFloat,weather:WinterWeather,targets:Targets?) {
        self.time=time
        self.terrain=terrain;self.weather=weather;self.size=size
        if weather.cfg.rolling,groundSeed==nil,time>=nextSeed {
            let x=max(14,min(size.width-14,(terrain.dock?.minX ?? (size.width*0.35))*0.72))
            groundSeed=add(at:pt(x,weather.floorY(x)+9),radius:9,on:.ground)
        }
        registerEdges(targets,weather,terrain)
        for ball in packed {
            let x=ball.position.x
            if case let .window(id)=ball.support {
                ball.isHidden = !weather.cfg.roof || !terrain.edges.contains{$0.id==id && $0.rect.minX<=x && x<=$0.rect.maxX}
            } else {
                ball.isHidden=false
                if ball.lastPointer==nil {
                    switch ball.support {
                    case .ground:ball.position.y=weather.floorY(x)+ball.radius
                    case .dock:
                        if let dock=terrain.dock,x>=dock.minX,x<=dock.maxX {ball.position.y=dock.maxY+5+ball.radius}
                        else {weather.spawn(.packed,ball.position,15,-4,ball.radius*2);remove(ball);continue}
                    default:break
                    }
                }
            }
            if ball===groundSeed && !weather.cfg.rolling && ball.radius<=9 {ball.isHidden=true}
            guard !ball.isHidden else{continue}
            let hit=CGRect(x:x-ball.radius-1,y:ball.position.y-ball.radius-1,width:ball.radius*2+2,height:ball.radius*2+2)
            targets?.object(ball,rect:hit,click:{[weak self] in
                ball.lastPointer=nil
                if ball.radius>=SnowPlay.breakRadius {weather.shatter(ball.position,radius:ball.radius);self?.remove(ball)}
            },grab:{p in
                ball.lastPointer=p;ball.offset=pt(ball.position.x-p.x,ball.position.y-p.y)
            },drag:{[weak self] p,end in self?.drag(ball,to:p,end:end)})
        }
    }
}
