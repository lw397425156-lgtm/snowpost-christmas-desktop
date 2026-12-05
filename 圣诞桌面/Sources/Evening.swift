import SpriteKit
import AppKit

final class Evening:SKScene {
    var targets:Targets?,finished:(()->Void)?
    private(set) var elapsed:CGFloat=0,closing=false,mailAvailable=false,deliveryCount=0
    private let measureTerrain:(NSScreen)->Terrain
    var screen:NSScreen,terrain:Terrain
    let visitor:RopeVisitor
    let post:Puppet,kids:[Puppet],sleigh:Sleigh,van=Van()
    let festival:Festival
    let duel=sprite(WinterArt.orb,13,13)
    var fightStart:CGFloat = -100,nextFight:CGFloat=13,faceDropped=true,duelDropped=true,flightStart:CGFloat = -10000
    let bank=SnowBank(),postRamps=PostRamps()
    let farewellSnow=sprite(WinterArt.orb,13,13)
    private var openedAt:CGFloat?
    private var deliveryTripStarted=false,away=false
    private var throwFrom:CGPoint?,impactTime:CGFloat?
    private var entryTravel:CGFloat=0
    private var postTravel:CGFloat?
    private var lastPostDeparture:CGFloat?
    private var postRequested=false
    private var arrived=false
    private var shellIndex = -1
    private var launchedSanta=false
    private var waitingForPresents=false
    func askForGifts() {
        waitingForPresents=true
        if sleigh.isHidden || sleigh.position.x>size.width-30 {dispatchSanta()}
    }
    func dispatchPost(){postRequested=true}
    let mail=sprite(Art.shared.letter,40,29),ball=sprite(WinterArt.orb,16,16)
    let treeLamp=TreeLamp()
    let rope=VisitorCable(),hatSnow=sprite(WinterArt.orb,16,16)
    let letterCard=LetterCard()
    private var clock:TimeInterval?,previous:TimeInterval?,lastSurvey:CGFloat = -2
    private var delivery:CGFloat = -100,kidAction:CGFloat = -100
    private var closingAt:CGFloat=0,bookOpen=false,prank=false,from=[CGPoint](),wasVisible=[Bool]()
    private var originalMail=CGPoint.zero,mouseAim=CGPoint.zero
    private var originalMailScale:CGFloat=1
    var roofProbe:CGRect? {terrain.roof}
    var diagnosticMailPoint:CGPoint {mail.position}
    var diagnosticPostPoint:CGPoint {post.position}
    var lastPoseWasPrank:Bool {prank}
    init(screen:NSScreen,skin:Skin,measureTerrain:@escaping(NSScreen)->Terrain=Terrain.measure){
        self.measureTerrain=measureTerrain
        self.screen=screen;terrain=measureTerrain(screen);festival=Festival(skin:skin)
        visitor=RopeVisitor(skin:skin.wearing(.ropeSanta));post=Puppet(.post,height:68,skin:skin)
        kids=[Puppet(.child,height:47,skin:skin),Puppet(.child,height:38,skin:skin)]
        sleigh=Sleigh(skin:skin);super.init(size:screen.frame.size)
        festival.play.packing.onDockRoll = { [weak bank] from,to,r in bank?.sweep(from:from,to:to,radius:r) }
        scaleMode = .resizeFill;backgroundColor = .clear
        for node in [festival,rope,van,post,kids[0],kids[1],visitor,sleigh,ball,hatSnow,mail,duel,letterCard]{addChild(node)}
        for (i,n) in [festival,rope,van,post,kids[0],kids[1],visitor,sleigh,ball,hatSnow,mail,duel,letterCard].enumerated(){n.zPosition=CGFloat(i)}
        addChild(postRamps);postRamps.zPosition = -1.1;postRamps.isHidden=true
        addChild(bank);bank.zPosition = -1;duel.isHidden=true
        cast.forEach{$0.isHidden=true}
        addChild(farewellSnow);farewellSnow.zPosition=ball.zPosition+0.1;farewellSnow.isHidden=true
        addChild(treeLamp);treeLamp.zPosition=rope.zPosition-0.1;treeLamp.isHidden=true
        rope.isHidden=true
        letterCard.isHidden=true;for n in [ball,hatSnow,mail]{n.isHidden=true}
    }
    required init?(coder:NSCoder){fatalError()}
    private func hit(_ id:Hit,_ center:CGPoint,_ w:CGFloat,_ h:CGFloat,_ enabled:Bool){
        let r=CGRect(x:center.x-w/2,y:center.y-h/2,width:w,height:h)
        targets?.place(id,enabled && !closing ? r.intersection(CGRect(origin:.zero,size:size)):nil)
    }
    private var cast:[SKNode]{[visitor,van,post,kids[0],kids[1],sleigh]}
    func stop(){
        guard !closing else{return};closing=true;closingAt=elapsed
        from=cast.map(\.position);wasVisible=cast.map{!$0.isHidden}
        treeLamp.release();visitor.hideDialogue();farewellSnow.isHidden=true
        originalMailScale=mail.xScale
        originalMail=bookOpen ? letterCard.position:mail.position
        mailAvailable=mailAvailable || bookOpen;bookOpen=false;letterCard.isHidden=true
        ball.isHidden=true;hatSnow.isHidden=true;targets?.hide()
    }
    func touch(_ id:Hit,at pointer:CGPoint){
        guard !closing else{return}
        switch id {
        case .post:
            guard arrived,!mailAvailable,!bookOpen,(openedAt==nil || deliveryTripStarted),elapsed-delivery>5.9 else{return}
            openedAt=nil;deliveryTripStarted=false;throwFrom=nil;impactTime=nil
            letterCard.write(ChristmasPostcards.shared.draw())
            faceDropped=false;delivery=elapsed;deliveryCount+=1;prank=deliveryCount==1 || Int.random(in:0..<3)==0
            bookOpen=false;letterCard.isHidden=true;mailAvailable=true
            mouseAim=pt(min(size.width-125,max(125,pointer.x+CGFloat(pointer.x>size.width-155 ? -42:32))),min(size.height-125,max(terrain.street+127,pointer.y+95)))
        case .letter:
            if bookOpen{bookOpen=false;letterCard.isHidden=true;mailAvailable=false;mail.isHidden=true}
            else if mailAvailable {
                bookOpen=true;openedAt=elapsed
                placeLetterCard()
                letterCard.isHidden=false;mail.isHidden=true
            }
        case .elf:visitor.interact(at:elapsed)
        case .child:kidAction=elapsed;startFight()
        case .santa:askForGifts()
        case .tree:festival.knockTree(elapsed)
        case .climber:festival.greet(elapsed)
        case .slider:festival.slide(elapsed)
        case .ball0,.ball1,.ball2:if let i=Hit.balls.firstIndex(of:id){festival.play.clickBall(i)}
        case .roller:festival.play.clickBall(3)
        case .snowman:festival.play.clickSnowman(at:pointer)
        }
    }
    override func update(_ currentTime: TimeInterval) {
        if clock==nil{clock=currentTime};elapsed=CGFloat(currentTime-(clock ?? currentTime))
        let dt=CGFloat(min(0.04,max(0.001,currentTime-(previous ?? currentTime))));previous=currentTime
        if elapsed-lastSurvey>0.14 && !closing{terrain=measureTerrain(screen);lastSurvey=elapsed}
        let suppress = !HolidaySettings.shared.fullScreenSnow && terrain.frontFullScreen
        alpha=suppress ? 0:1
        if suppress && !closing {
            for gift in festival.weather.fallen where gift.held {gift.held=false;gift.rest=false;gift.v = .zero}
            treeLamp.release();festival.play.cancelGestures();targets?.hide();return
        }
        scenery(dt)
        if closing{goHome(dt);return}
        visitor.descend(in:size,time:elapsed,weather:festival.weather)
        updateRope()
        treeLamp.registerTargets(targets,in:CGRect(x:0,y:0,width:size.width,height:max(0,size.height-terrain.menuInset)))
        targets?.finishObjects()
        targets?.place(.elf,visitor.canInteract ? visitor.touchBounds.intersection(CGRect(origin:.zero,size:size)):nil)
        drive(dt);children(dt);updateFarewellSnow();flight(dt);deliveryProps();extraEffects()
    }
    private func scenery(_ dt:CGFloat){
        let t=elapsed,fade=closing ? 1-ease((t-closingAt-1.9)/1.65):ease(t/2.1)
        let cfg=HolidaySettings.shared
        bank.paint(edge:cfg.dock ? terrain.dock:nil,t:t,wheel:van.isHidden ? nil:van.position.x,fade:fade)
        festival.tick(self,dt,fade)

    }
    func startFight(){fightStart=elapsed;nextFight=elapsed+19;duelDropped=false}
    func dispatchSanta(){flightStart=elapsed;launchedSanta=true}
    private func updateRope() {
        let closingFade=closing ? 1-ease((elapsed-closingAt)/2.3):1
        rope.draw(in:size,reveal:visitor.reveal,sway:visitor.sway,time:elapsed)
        treeLamp.update(size:size,menu:terrain.menuInset,reveal:visitor.reveal,wind:HolidaySettings.shared.wind,time:elapsed)
        treeLamp.alpha *= closingFade
        visitor.illuminate(from:treeLamp)
        rope.alpha=closingFade;visitor.alpha=closingFade
    }
    private func drive(_ dt:CGFloat){
        let t=elapsed-1.45,road=PostRoad(width:size.width,dock:terrain.dock)
        let home=road.stopX
        let cfg=HolidaySettings.shared
        let shell=min(max(0,cfg.postShell),MailShell.all.count-1)
        if shellIndex != shell {
            shellIndex=shell
            let finish=MailShell.all[shell]
            van.chassis.texture=Art.trucks[shell];van.cabFront.texture=Art.fronts[shell]
            van.door.fillColor=tint(finish.body);van.door.strokeColor=tint(finish.dark)
        }
        if t>=0 {entryTravel+=dt*cfg.postSpeed}
        let u=clamp(entryTravel/3.65),travel=ease(u)
        let brake=clamp((u-0.65)/0.35),ring=max(0,entryTravel-3.65)
        let d=deliveryCount==0 ? -1:elapsed-delivery
        let readAge=openedAt.map{elapsed-$0} ?? -1
        let tripDue=cfg.postLoop && elapsed-(lastPostDeparture ?? elapsed)>=cfg.postInterval
        var x=away ? size.width+120:blend(-100,home,travel)+4*sin(11*ring)*exp(-5*ring)
        if u>=1 && lastPostDeparture==nil {lastPostDeparture=elapsed}
        if u>=1 && postTravel==nil {
            if !deliveryTripStarted && readAge>=2.15 {
                deliveryTripStarted=true;postRequested=false
                postTravel=0;lastPostDeparture=elapsed
            } else if (deliveryCount==0 || deliveryTripStarted) && (postRequested || tripDue) {
                postRequested=false;postTravel=away ? 4:0;away=false;lastPostDeparture=elapsed
            }
        }
        if let progress=postTravel {
            let step=progress+dt*cfg.postSpeed
            if progress<4 && step>=4 {
                away=true;postTravel=nil;x=size.width+120
            } else {
                x=step<4 ? blend(home,size.width+120,ease(step/4)):blend(-120,home,ease((step-4)/4))
                postTravel=step<8 ? step:nil
            }
        }
        arrived=u>=1 && postTravel==nil && !away
        let roadPose=road.pose(at:x)
        let y=roadPose.height
        van.isHidden=t<0;van.position=pt(x,y)
        postRamps.follow(van,on:road)
        let door=ease(d/0.32)*(1-ease((readAge-1.86)/0.28))
        van.roll(x,pitch:roadPose.pitch+0.018*arc(brake),open:door)
        let out=ease((d-0.36)/0.54)*(1-ease((readAge-1.13)/0.86))
        let hop=arc((d-0.36)/0.54)*20+arc((readAge-1.13)/0.86)*17
        let crouch=arc(d/0.36),footfall=arc((d-0.9)/0.18),windup=arc((d-1.12)/0.48),snap=arc((d-1.59)/0.22),hitBeat=prank ? arc((d-2.88)/0.24):0
        let forward=blend(26,77,out)
        let pose:Pose = prank && d>=3.11 && d<4.65 ? .glare:snap>0.05 ? .bite:windup>0.4 ? .chew:d>4.2 && d<5.1 ? .swaggerPlant:.idle
        let driverHeight=blend(0.63,1,out);post.setScale(driverHeight)
        seatDriver(standing:out,time:t)
        let scoop=arc(readAge/1.02)
        post.position=van.convert(pt(forward-7*windup+snap*8,blend(25,1,out)+hop-3*scoop),to:self)
        post.act(Acting(pose:pose,stretch:1-0.28*scoop-0.16*crouch-0.21*footfall-0.10*windup+0.13*snap-0.15*hitBeat,
                        lean:-0.32*scoop+0.07*arc(brake)-0.14*exp(-5*ring)*sin(10*ring)+0.17*windup-0.28*snap-0.19*hitBeat,reach:max(snap,scoop)),elapsed,dt)
        hit(.post,pt(x+blend(14,77,out),y+39),out>0.6 ? 67:109,72,arrived)
    }
    private func updateFarewellSnow() {
        farewellSnow.isHidden=true
        guard let opened=openedAt else{return}
        let age=elapsed-opened
        guard age>=0.22,impactTime==nil else{return}
        let cab=van.convert(pt(35,43),to:self)
        farewellSnow.isHidden=false
        if age<2.80 {
            let hand=pt(post.position.x+18,post.position.y+26)
            let ground=pt(van.position.x+92,van.position.y+6.5)
            let grip=between(ground,hand,ease((age-0.48)/0.50))
            farewellSnow.position=between(grip,cab,ease((age-1.22)/0.74))
            farewellSnow.setScale(0.6+0.4*ease((age-0.22)/0.42))
            return
        }
        if throwFrom==nil {throwFrom=cab}
        let u=clamp((age-2.80)/0.78)
        let target=pt(kids[0].position.x-4,kids[0].position.y+kids[0].height*0.64)
        farewellSnow.position=between(throwFrom!,target,u)
        farewellSnow.position.y+=arc(u)*49
        if u>=1 {
            impactTime=elapsed;farewellSnow.isHidden=true
            festival.weather.burst(target,count:16)
        }
    }
    private func seatDriver(standing:CGFloat,time:CGFloat) {
        van.showDriver(post.skin,standing:standing,time:time)
        post.alpha=ease((standing-0.18)/0.57)
        post.isHidden=van.isHidden || post.alpha==0
    }
    private func children(_ dt:CGFloat){
        let t=elapsed,ground=terrain.street+1,act=t-delivery
        for (i,child) in kids.enumerated(){
            let k=CGFloat(i),age=t-3.0-k*0.71,u=clamp(age/(2.7+k*0.42)),v=ease(u)
            let idleTime=max(0,age-3.4-k*0.4)
            let wander=(18+8*k)*sin(idleTime*0.62)*ease(idleTime/1.6)
            let stopX=min(size.width-32-(1-k)*51,size.width*0.48+210+k*51)
            let x=blend(size.width+70+k*64,stopX,v)+wander
            let dist=size.width+70+k*64-x,step=dist/(child.height*0.48)*2 * .pi
            let move=sin(u * .pi)+0.29*ease(idleTime/1.6)*abs(cos(idleTime*0.62)),run=sin(u * .pi)>0.17
            let sneak=arc((act-1.86-k*0.12)/0.53),toss=arc((act-2.41-k*0.12)/0.27)
            let flinch=i==0 ? (impactTime.map{arc((t-$0)/0.54)} ?? 0):0
            let reaction=flinch*1.45+arc((t-kidAction-k*0.17)/0.5)+arc((t-fightStart-(i==0 ? 2.28:0.98))/0.32)
            child.position=pt(x,ground+max(0,sin(step))*5*move+reaction*8)
            child.isHidden=age<0
            let pose:Pose=flinch>0.15 ? .glare:run ? (cos(step)>0 ? .run:.stride):prank && act>3.1 && act<4.6 ? .swaggerPlant:.idle
            child.act(Acting(pose:pose,stretch:1-0.10*move*cos(step)-(prank ? sneak*0.13:0),
                lean:0.09*move+(prank ? 0.16*sneak-0.23*toss:0),step:step,walk:move*0.47,reach:toss,facing:-1),t+k,dt)
        }
        let groupCenter=between(kids[0].position,kids[1].position,0.5)
        hit(.child,pt(groupCenter.x,groupCenter.y+25),91,52,t>5.7)
    }
    private func flight(_ dt:CGFloat){
        let cfg=HolidaySettings.shared
        if cfg.sleighLoop && ((!launchedSanta && elapsed>=6.4) || (launchedSanta && elapsed-flightStart>=cfg.flightInterval)) {
            dispatchSanta()
        }
        let age=elapsed-flightStart,u=clamp(age/14)
        guard launchedSanta && age>=0 && age<14 else {
            sleigh.isHidden=true;targets?.place(.santa,nil);return
        }
        let passage:CGFloat
        if u<0.44 {passage=0.48*ease(u/0.44)}
        else if u<0.62 {passage=0.48+0.04*ease((u-0.44)/0.18)}
        else {passage=0.52+0.48*ease((u-0.62)/0.38)}
        let x=blend(-280,size.width+185,passage)
        // Descend from high left, pass close to the Dock, then climb out to the right.
        let sky=size.height*0.77,low=min(sky-24,terrain.street+max(95,size.height*0.16))
        let descend=ease((u-0.04)/0.39)*(1-ease((u-0.62)/0.34))
        let y=blend(sky,low,descend)+6*sin(2 * .pi*u*2)
        sleigh.isHidden=false
        sleigh.position=pt(x,y);sleigh.zRotation = -0.10*arc((u-0.04)/0.39)+0.13*arc((u-0.62)/0.34)
        if !sleigh.isHidden && waitingForPresents && x>60 && x<size.width-30 {
            for speed:CGFloat in [-75,-12,62] {festival.weather.spawn(.present,pt(x-32,y+15),speed,55,21)}
            waitingForPresents=false;sleigh.toss(at:elapsed)
        }
        sleigh.fly(elapsed,dt);hit(.santa,pt(x-7,y+24),95,74,!sleigh.isHidden)
    }
    private func placeLetterCard() {
        let bottom=terrain.dock?.maxY ?? 0
        let bounds=CGRect(x:8,y:bottom+8,width:max(1,size.width-16),
                          height:max(1,size.height-terrain.menuInset-bottom-16))
        letterCard.place(near:mail.position,in:bounds)
    }
    private func deliveryProps(){
        let age=elapsed-delivery,u=clamp((age-1.64)/0.79),hand=pt(van.position.x+103,van.position.y+39)
        mail.isHidden = !mailAvailable || bookOpen || age<1.04
        var q=between(hand,mouseAim,u);q.y+=arc(u)*67
        if age<1.64 {q=pt(post.position.x+17,post.position.y+30+6*sin(age*6))}
        mail.position=q;mail.zRotation=(1-u)*sin(u*4.2)*0.8+0.07;mail.setScale(blend(0.36,2,ease(u)))
        if bookOpen {placeLetterCard()}
        let bounds=bookOpen ? letterCard.pageBounds:mail.frame.insetBy(dx:-4,dy:-4)
        targets?.place(.letter,mailAvailable && age>2.38 ? bounds.intersection(frame):nil)
        let flight=clamp((age-2.46)/0.44),hitPoint=pt(post.position.x+3,post.position.y+54)
        let child=kids[0].position
        ball.isHidden = !prank || age<2.03 || age>=2.90
        ball.position=between(pt(child.x-15,child.y+20),hitPoint,flight);ball.position.y+=arc(flight)*45
        hatSnow.isHidden = !prank || age<2.9 || age>=4.3
        hatSnow.position=pt(hitPoint.x+ease((age-4.14)/0.16)*18,hitPoint.y-36*ease((age-4.14)/0.16))
    }
    private func extraEffects(){
        if prank && !faceDropped && elapsed-delivery>=4.3 {
            faceDropped=true;festival.weather.spawn(.clump,hatSnow.position,26,-33,16)
        }
        if elapsed>nextFight && !kids[0].isHidden{startFight()}
        let age=elapsed-fightStart
        let back=age>1.22
        let from=kids[back ? 1:0].position,to=kids[back ? 0:1].position
        let u=clamp((age-(back ? 1.62:0.31))/0.67)
        duel.isHidden=age<0 || age>2.45
        duel.position=between(pt(from.x,from.y+19),pt(to.x,to.y+24),u)
        duel.position.y+=arc(u)*39
        if age>=2.45 && !duelDropped{duelDropped=true;festival.weather.spawn(.clump,duel.position,-32,17,13)}
    }
    private func goHome(_ dt:CGFloat){
        let t=elapsed-closingAt,street=terrain.street,w=size.width
        let road=PostRoad(width:w,dock:terrain.dock)
        let points=[pt(from[0].x-64,size.height+100),pt(w+170,3),pt(w+195,street+26),pt(w+100,street),pt(w+70,street),pt(w+220,size.height+60)]
        let delays:[CGFloat]=[1.1,1.6,1.6,0.65,0.31,0.95],durations:[CGFloat]=[2.3,2.25,2.25,2.25,2.1,2.8]
        for (i,node) in cast.enumerated() {
            guard wasVisible[i] else{node.isHidden=true;continue}
            if node === visitor {continue} // Fade with its cable as the workshop closes.
            let age=t-delays[i],u=clamp(age/durations[i]),v=u*u
            var p=between(from[i],points[i],v);if i==5{p.y+=arc(u)*30}
            if i==2 && wasVisible[1] {
                let seat=pt(from[1].x+26,from[1].y+25),j=ease(t/0.88)
                p=between(between(from[i],seat,j),pt(van.position.x+26,van.position.y+25),ease((t-0.88)/0.5))
                p.y+=arc(t/0.88)*15;post.setScale(blend(post.xScale,0.72,ease(t/0.9)))
            }
            node.position=p;node.isHidden=u>=1
            if i==1 {
                let roadPose=road.pose(at:p.x)
                van.position.y=roadPose.height
                van.roll(p.x,pitch:roadPose.pitch,open:wasVisible[2] ? 1-ease(t/0.95):0)
            }
            if i==2 {post.act(Acting(stretch:1-0.13*arc(t/0.35),lean:0.09*arc(u)),elapsed,dt)}
            if i==3 || i==4 {let dist=p.x-from[i].x,step=dist/22*2 * .pi,move=sin(u * .pi)
                let kid=kids[i-3];kid.position.y+=abs(sin(step))*3*move
                kid.act(Acting(pose:u>0.12 ? (cos(step)>0 ? .run:.stride):.idle,stretch:1-0.17*arc(t/0.42),step:step,walk:move,facing:1),elapsed,dt)}
            if i==5{sleigh.fly(elapsed,dt)}
        }
        postRamps.follow(van,on:road)
        let exitStand=clamp((from[2].x-from[1].x-26)/51)*(1-ease(t/0.88))
        seatDriver(standing:wasVisible[2] ? exitStand:0,time:elapsed)
        updateRope();duel.isHidden=true
        if wasVisible[3] && t<0.9{ball.isHidden=false;ball.position=pt(kids[0].position.x-14,kids[0].position.y+8+ease(t/0.7)*15)}else{ball.isHidden=true}
        if mailAvailable && t<1.0{mail.isHidden=false;mail.position=between(originalMail,pt(van.position.x,van.position.y+40),ease(t));mail.setScale(blend(originalMailScale,0.2,ease(t)))}else{mail.isHidden=true}
        if t>3.95{let done=finished;finished=nil;done?()}
    }
}
