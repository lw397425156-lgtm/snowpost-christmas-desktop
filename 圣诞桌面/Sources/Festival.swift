import SpriteKit

final class Festival:SKNode {
    let play:SnowPlay
    let weather=WinterWeather(),climber:Puppet,slider:Puppet
    let plow=sprite(WinterArt.plow,77,43),load=PlowRidge(),ladder=SKShapeNode()
    private var companionSkins:[BuddyKind:Skin]
    var companions=[Companion]()
    private var roster=[Int]()
    private var shakenTree=1
    private(set) var dockShakes=0
    private var lastDockX:CGFloat?
    let trees:[SKSpriteNode] = [(73,96),(46,61),(39,52),(37,49),(42,55),(47,61),(37,49),(42,55)].map {
        sprite(WinterArt.tree,CGFloat($0.0),CGFloat($0.1))
    }
    private enum PlowLeg { case parked, dock, approachGround, ground }
    private var plowLeg = PlowLeg.parked
    private var truckTravel:CGFloat=0, collected:CGFloat=0, unloaded:CGFloat=0
    private var landingHeight:CGFloat?
    private var scheduledInterval:CGFloat?, nextPlow:CGFloat?
    private var treeStart:CGFloat = -100,meet:CGFloat = -100,slideStart:CGFloat=2,nextGift:CGFloat=0
    private var treeContact=false,greetContact=false
    var greetings=0,treeHits=0,plowDumps=0
    let bubble=SKShapeNode(rectOf:CGSize(width:116,height:23),cornerRadius:8)
    let talking=SKLabelNode(fontNamed:"PingFangSC-Semibold"),heart=SKLabelNode(fontNamed:"AppleColorEmoji")
    init(skin:Skin){
        companionSkins=Dictionary(uniqueKeysWithValues:BuddyKind.allCases.filter{$0 != .deer}.map{kind in
            (kind,kind.outfit.map(skin.wearing) ?? skin)
        })
        play=SnowPlay(skin:skin)
        climber=Puppet(.elf,height:39,skin:skin);slider=Puppet(.child,height:33,skin:skin)
        super.init();for n in [weather,play,ladder,climber,slider,plow,load,bubble,heart,talking]+trees{addChild(n)}
        for n in trees{n.anchorPoint=pt(0.5,0);n.zPosition=3}
        for n in [climber,slider,plow,load,play,heart,talking]{n.zPosition=5}
        plow.isHidden=true;load.isHidden=true;ladder.strokeColor=tint(0xc29860);ladder.lineWidth=2.4;ladder.fillColor = .clear
        bubble.zPosition=4.95;bubble.fillColor=tint(0xfff4dc,0.97);bubble.strokeColor=tint(0xbea579);talking.fontSize=12;talking.fontColor=tint(0x573d31)
        weather.onWindowChange={ [weak play] id,old,new in play?.windowChanged(id,old,new) }
        play.weather=weather
        heart.text="💕";heart.fontSize=18
    }
    required init?(coder:NSCoder){fatalError()}
    func plowNow() {
        guard plowLeg == .parked else {return}
        plowLeg = .dock
        truckTravel=0;collected=0;unloaded=0;landingHeight=nil
        plow.xScale=1;load.xScale=1;load.alpha=1;nextPlow=nil
    }
    func flyGift(_ p:CGPoint){weather.spawn(.present,pt(p.x-35,p.y+15),.random(in:-52 ... -15),.random(in:0...38),.random(in:14...21))}
    func knockTree(_ t:CGFloat,index:Int=1){
        guard trees.indices.contains(index),!trees[index].isHidden else{return}
        guard t-treeStart>0.65 else{return};shakenTree=index;treeStart=t;treeHits+=1
        let p=trees[index].position
        for n in 0..<4{weather.spawn(.present,pt(p.x,p.y+33+CGFloat(n)*3),CGFloat(n-2)*30+11,.random(in:55...112),CGFloat.random(in:10...16))}
    }
    func greet(_ t:CGFloat){guard t-meet>2.8 else{return};meet=t;greetings+=1;talking.text=greetings%2==1 ? "给你留了封信！":"一起堆雪人吧！"}
    func slide(_ t:CGFloat){slideStart=t}
    func tick(_ s:Evening,_ dt:CGFloat,_ fade:CGFloat){
        let t=s.elapsed,w=s.size.width,cfg=weather.cfg
        weather.tick(s.size,terrain:s.terrain,dt:dt,t:t,fade:fade)
        let lane=s.terrain.dock ?? CGRect(x:w*0.21,y:0,width:w*0.58,height:max(2,s.terrain.street))
        if s.closing {alpha=fade;return}
        alpha=1
        trees[0].position=pt(max(48,lane.minX*0.48),weather.floorY(lane.minX*0.48))
        trees[1].position=pt(lane.minX+lane.width*0.31,lane.maxY+4)
        trees[2].position=pt(min(w-30,(lane.maxX+w)/2),weather.floorY((lane.maxX+w)/2))
        for (i,tree) in trees.enumerated() {
            tree.isHidden=i>=cfg.treeCount
            if i>=3 {let x=w*(0.12+0.76*(CGFloat(i-3)+0.5)/5);tree.position=pt(x,s.terrain.dock?.contains(pt(x,1))==true ? lane.maxY+3:weather.floorY(x))}
            let age=t-treeStart
            tree.zRotation=i==shakenTree && age<1.5 ? 0.32*exp(-3.6*age)*sin(age*21):0
            if !tree.isHidden && i != 1 {
                s.targets?.object(tree,rect:tree.frame.insetBy(dx:tree.size.width*0.21,dy:2),click:{[weak self,weak s] in self?.knockTree(s?.elapsed ?? t,index:i)})
            }
        }
        updateCompanions(s,dt)
        let mouse=NSEvent.mouseLocation
        dockMotion(at:pt(mouse.x-s.screen.frame.minX,mouse.y-s.screen.frame.minY),dock:s.terrain.dock,magnifies:s.terrain.dockMagnifies,bank:s.bank)
        let stageSize=s.size
        for gift in weather.fallen where gift.kind == .present {
            let rect=gift.node.frame.insetBy(dx:-2,dy:-2).intersection(CGRect(origin:.zero,size:s.size))
            s.targets?.object(gift,rect:rect,click:{[weak weather] in weather?.openGift(gift)},grab:{ _ in
                gift.held=true;gift.node.removeAllActions()
            },drag:{ point,end in
                gift.node.position=pt(min(max(2,point.x),stageSize.width-2),min(max(2,point.y),stageSize.height-2));gift.v = .zero;gift.node.zRotation=0;gift.node.alpha=1
                gift.rest=false;gift.bounced=false;gift.age=0;gift.held = !end
            })
        }
        updatePlow(scene:s,dt:dt)
        if !s.sleigh.isHidden && cfg.autoGifts && t>nextGift && s.sleigh.position.x>35 && s.sleigh.position.x<w-18{flyGift(s.sleigh.position);s.sleigh.toss(at:t);nextGift=t+0.85}
        let base=pt(lane.minX-31,weather.floorY(lane.minX-31)),top=pt(lane.minX+7,lane.maxY+4)
        let cycle=t.truncatingRemainder(dividingBy:34)
        let meetingX=s.kids[0].position.x-32
        let routeEnd=max(trees[1].position.x+30,min(lane.maxX-18,meetingX))
        let advance=ease((cycle-6.2)/7.2),retreat=ease((cycle-18)/9)
        let ladderUp=ease((cycle-1.3)/1.0)*(1-ease((cycle-31)/1.5))
        let tip=pt(blend(base.x-42,top.x,ladderUp),blend(base.y+8,top.y,ladderUp))
        let ladderPath=CGMutablePath()
        func rung(_ a:CGPoint,_ b:CGPoint){ladderPath.move(to:a);ladderPath.addLine(to:b)}
        for off in [-6.0,6.0]{rung(pt(base.x+off,base.y),pt(tip.x+off,tip.y))}
        for i in 0...6{let p=between(base,tip,CGFloat(i)/6);rung(pt(p.x-6,p.y),pt(p.x+6,p.y))}
        ladder.path=ladderPath;ladder.alpha=ease(cycle/1.2)*(1-ease((cycle-32)/2))
        let progress=ease((cycle-2.35)/3.5)*(1-ease((cycle-27.8)/3.3))
        var cp=between(base,top,progress);cp.x+=blend(-46,0,ease(cycle/1.8))+(routeEnd-top.x)*advance*(1-retreat)
        let walk=sin(.pi*clamp((cycle-2.35)/3.5))+sin(.pi*clamp((cycle-6.2)/7.2))+sin(.pi*clamp((cycle-18)/9))
        let beat=cp.x/4.2+cp.y/3.2;cp.y+=abs(sin(beat))*walk*2
        climber.position=cp;climber.act(Acting(stretch:1-0.045*walk*cos(beat),lean:-0.07*walk,step:beat,walk:min(1,walk),reach:progress<1 ? walk:0,facing:retreat>0.1 ? -1:1),t,dt)
        let touch=abs(cp.x-trees[1].position.x)<22
        if touch && !treeContact{knockTree(t)};treeContact=touch
        let nearby = !s.kids[0].isHidden && abs(cp.x-s.kids[0].position.x)<57
        if nearby && !greetContact{greet(t)};greetContact=nearby
        let g=t-meet;heart.isHidden=g>2.8;talking.isHidden=g>2.8
        heart.position=pt(cp.x+14,cp.y+51+g*8);heart.alpha=clamp(2.8-g);talking.position=pt(cp.x,cp.y+81);talking.alpha=heart.alpha;bubble.isHidden=talking.isHidden;bubble.position=pt(cp.x,cp.y+85);bubble.alpha=heart.alpha
        if !talking.isHidden && g>1.45{talking.text="好呀，我来！";talking.position.x=s.kids[0].position.x;bubble.position.x=talking.position.x}
        let slide=(t-slideStart).truncatingRemainder(dividingBy:18),u=clamp(slide/1.5),v=clamp((slide-1.5)/1.1)
        let tree=trees[0].position
        slider.position=pt(tree.x+29*u+64*v,tree.y+82*(1-u*u)+arc(v)*36)
        slider.zRotation=0.22*arc(u)-0.48*arc(v);slider.isHidden=trees[0].isHidden || slide<0 || slide>7.5;slider.alpha=1-ease((slide-6.4)/1.1)
        slider.act(Acting(stretch:1-0.16*arc((slide-2.6)/0.3)+0.06*arc(v),lean:-0.13*arc(u)),t,dt)
        play.packing.update(terrain:s.terrain,size:s.size,time:t,weather:weather,targets:s.targets)
        play.update(t,s.terrain,lane,targets:s.targets)
        func target(_ hit:Hit,_ n:SKNode,_ w:CGFloat,_ h:CGFloat){s.targets?.place(hit,n.isHidden ? nil:CGRect(x:n.position.x-w/2,y:n.position.y,width:w,height:h))}
        target(.tree,trees[1],37,58);target(.climber,climber,31,39);target(.slider,slider,32,34)
    }
    private func updatePlow(scene:Evening,dt:CGFloat) {
        let cfg=weather.cfg
        if plowLeg == .parked {
            guard cfg.timedPlow else {nextPlow=nil;return}
            if nextPlow == nil || scheduledInterval != cfg.plowInterval {
                scheduledInterval=cfg.plowInterval
                nextPlow=scene.elapsed+cfg.plowInterval
            }
            guard let due=nextPlow,scene.elapsed>=due else {return}
            plowNow()
        }

        let step=dt*cfg.plowSpeed
        let roadSpeed=max(95,scene.size.width/7)
        switch plowLeg {
        case .dock:
            if cfg.dock,let dock=scene.terrain.dock {
                sweepDock(scene:scene,rail:dock,step:step)
            } else if truckTravel>0 {
                unload(to:1,at:load.position.x)
                plowLeg = .approachGround;load.isHidden=true
            } else {
                beginGround()
            }
        case .approachGround:
            plow.position.x-=roadSpeed*step
            plow.position.y=max(21,plow.position.y-100*step)
            plow.zRotation=0
            if plow.position.x <= -45 {beginGround()}
        case .ground:
            plow.position.x+=roadSpeed*step
            let blade=plow.position.x+35
            collected+=weather.scrapeGround(through:blade)
            load.display(area:collected,at:pt(blade,1))
            if plow.position.x>scene.size.width+45 {
                plowLeg = .parked;plow.isHidden=true;load.isHidden=true
                scene.bank.finishPlowing(at:scene.elapsed)
                weather.finishGroundPass()
            }
        case .parked: break
        }
    }
    private func beginGround() {
        plowLeg = .ground;collected=0
        plow.xScale = -1;load.xScale = -1
        plow.zRotation=0;plow.alpha=1;load.alpha=1
        plow.position=pt(-45,21);plow.isHidden=false
        load.display(area:0,at:pt(-10,1))
    }
    private func sweepDock(scene:Evening,rail:CGRect,step:CGFloat) {
        let oldProgress=ease(truckTravel/6.3)
        truckTravel+=step
        let d=truckTravel,fall=ease((d-6.3)/0.72)
        // Both blade positions follow the current rail when the Dock changes size.
        let previous=blend(rail.maxX+2,rail.minX-2,oldProgress)
        let blade=blend(rail.maxX+2,rail.minX-2,ease(d/6.3))
        collected+=scene.bank.scrape(from:previous,to:blade,time:scene.elapsed)
        if fall>0 && landingHeight==nil {
            landingHeight=weather.floorY(max(0,rail.minX-load.breadth*0.52))
        }
        let tip=pt(blade-fall*9,blend(rail.maxY,landingHeight ?? rail.maxY,fall))
        load.display(area:collected,at:tip)
        plow.position=pt(blade+35-100*ease((d-6.4)/1.45),blend(rail.maxY,2,fall)+19)
        plow.zRotation=0.25*arc(fall);plow.alpha=ease(d/0.23);plow.isHidden=false
        let settled=ease((d-6.94)/0.55)
        if settled>unloaded {
            unload(to:settled,at:tip.x)
            if settled>=1 {plowDumps+=1}
        }
        load.alpha=1-settled
        if d>=7.85 {plowLeg = .approachGround;load.isHidden=true}
    }
    private func unload(to fraction:CGFloat,at blade:CGFloat) {
        let width=load.breadth
        weather.depositSnow(collected*(fraction-unloaded),at:max(0,blade-width*0.45),width:width*1.30)
        unloaded=fraction
    }
    func dockMotion(at p:CGPoint,dock:CGRect?,magnifies:Bool,bank:SnowBank) {
        guard weather.cfg.dockShake,weather.cfg.dock,magnifies,let dock,dock.insetBy(dx:0,dy:-3).contains(p) else{lastDockX=nil;return}
        guard lastDockX.map({abs($0-p.x)>32}) ?? true else{return}
        lastDockX=p.x;dockShakes+=1
        bank.sweep(from:p.x-12,to:p.x+12,radius:12)
        weather.burst(pt(p.x,dock.maxY+6),count:9)
    }
    func dressCompanions(elf:Skin,deer:Skin?,outfit:(DragonOutfit)->Skin) {
        for kind in BuddyKind.allCases {companionSkins[kind]=kind == .deer ? deer:(kind.outfit.map(outfit) ?? elf)}
        for buddy in companions {buddy.setSkin(companionSkins[buddy.kind])}
    }
    private func updateCompanions(_ scene:Evening,_ dt:CGFloat){
        let counts=weather.cfg.buddyCounts
        if roster != counts {
            roster=counts
            for n in companions {n.removeFromParent()}
            companions=[]
            for kind in BuddyKind.allCases {
                let count=counts.indices.contains(kind.rawValue) ? min(3,max(0,counts[kind.rawValue])):0
                for _ in 0..<count {
                    let n=Companion(kind:kind,skin:companionSkins[kind])
                    companions.append(n);n.zPosition=5;addChild(n)
                }
            }
        }
        for (i,n) in companions.enumerated(){
            n.walk(scene.elapsed,dt,spot:i,width:scene.size.width){ x in
                if let d=scene.terrain.dock,x>=d.minX,x<=d.maxX {return d.maxY+4}
                return self.weather.floorY(x)
            }
            scene.targets?.object(n,rect:n.calculateAccumulatedFrame(),click:{[weak scene] in n.greet(scene?.elapsed ?? 0)})
        }
    }
}
