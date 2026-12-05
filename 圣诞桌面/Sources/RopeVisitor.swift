import SpriteKit

final class RopeVisitor:SKNode {
    let body=SKSpriteNode()
    private let gifts=SackGifts(),sack=GiftSack()
    private let rightArm=ClimbingLimb(arm:true,mirroredElbow:true)
    private var bagInFront=false
    private static let standardSack:SKTexture? = {
        guard let url=Bundle.main.url(forResource:"rope-sack",withExtension:"png",subdirectory:"MilkDragon"),
              let image=NSImage(contentsOf:url) else{return nil}
        return SKTexture(image:image)
    }()
    private let question=RopeVisitor.bubble("?",width:25)
    private let speech=RopeVisitor.bubble("烟囱哪去了？",width:105)
    private let decision=RopeVisitor.bubble("算了就这样把礼物撒出去吧",width:194)
    private static let firstLineDuration:CGFloat=2.55,secondLineDuration:CGFloat=3.0,slideDuration:CGFloat=2.65
    private var asked:CGFloat?
    private var tossStart:CGFloat?,queuedTosses=0
    private(set) var seated=false
    var canInteract:Bool { waiting || seated }
    private var start:CGFloat=0
    private var parts:ClimbingSkin?
    private let rearLeg=ClimbingLimb(far:true),leg=ClimbingLimb(),arm=ClimbingLimb(arm:true)
    private let blur=SKUniform(name:"u_streak",float:0),crossing=SKUniform(name:"u_crossing",float:0)
    private var articulated:Bool {(parts?.core != nil || parts?.coat != nil)}
    private let neck=SKNode(),front=SKSpriteNode(),profile=SKSpriteNode(),contact=SKShapeNode()
    private let lampLevel=SKUniform(name:"u_lamp",float:0)
    private static let lightFunction="""
        vec4 warmSurface(vec4 pixel, float strength) {
            pixel.rgb+=(vec3(pixel.a)-pixel.rgb)*vec3(1.0,0.72,0.31)*strength;
            return pixel;
        }
        """
    private lazy var warmShader=SKShader(source:Self.lightFunction + """
        void main() { gl_FragColor=warmSurface(SKDefaultShading(),u_lamp*(0.27+0.31*v_tex_coord.y)); }
        """,uniforms:[lampLevel])
    private lazy var turnShader=SKShader(source:Self.lightFunction + """
        void main() {
            vec2 uv=v_tex_coord, d=vec2(u_streak,0.10*u_streak);
            vec4 sum=vec4(0.0);
            for(int i=-6;i<=6;i++){
                float f=float(i)/6.0;
                vec2 v=clamp(uv+d*f,0.0,1.0);
                vec4 a=texture2D(u_texture,v);
                vec4 b=texture2D(u_texture,vec2(1.0-v.x,v.y));
                sum+=mix(a,b,u_crossing)*(7.0-abs(float(i)))/49.0;
            }
            gl_FragColor=warmSurface(sum,u_lamp*(0.27+0.31*v_tex_coord.y));
        }
        """,uniforms:[blur,crossing,lampLevel])
    private var neutral:SKTexture?, puzzled:SKTexture?
    private(set) var reveal:CGFloat=0,sway:CGFloat=0
    private(set) var waiting=false
    let height:CGFloat=106

    init(skin:Skin) {
        super.init()
        addChild(neck);neck.zPosition = 1.0;neck.addChild(front);neck.addChild(profile)
        addChild(body);addChild(contact);contact.zPosition=0.2;contact.lineWidth=2.2
        contact.lineCap = .round;contact.fillColor = .clear
        addChild(rearLeg);rearLeg.zPosition = -0.15
        addChild(arm);arm.zPosition=0.49;arm.enableOpenPalm()
        addChild(rightArm);rightArm.zPosition=0.56
        addChild(sack)
        addChild(leg);leg.zPosition=0.25
        addChild(gifts);gifts.zPosition=0.62
        addChild(question);addChild(speech);addChild(decision)
        setSkin(skin);hideDialogue()
    }
    required init?(coder:NSCoder){fatalError()}

    private static func bubble(_ text:String,width:CGFloat)->SKNode {
        let node=SKNode()
        let tail=SKShapeNode()
        let path=CGMutablePath();path.move(to:pt(-5,-8));path.addLine(to:pt(-8,-17))
        path.addLine(to:pt(3,-10));path.closeSubpath();tail.path=path
        tail.fillColor=tint(0xfff3d7);tail.strokeColor=tint(0xae7736);node.addChild(tail)
        let box=SKShapeNode(rectOf:CGSize(width:width,height:25),cornerRadius:10)
        box.fillColor=tail.fillColor;box.strokeColor=tail.strokeColor;node.addChild(box)
        let label=SKLabelNode(fontNamed:"PingFangSC-Semibold")
        label.text=text;label.fontColor=tint(0x6b3024);label.fontSize=text=="?" ? 18:14
        label.verticalAlignmentMode = .center;node.addChild(label);node.zPosition=2
        return node
    }
    func setSkin(_ skin:Skin) {
        let texture=skin.climbing?.torso ?? skin.images[.idle]!
        parts=skin.climbing;neutral=texture;puzzled=skin.puzzled
        body.texture=texture
        let h:CGFloat=parts==nil ? height:96
        body.size=CGSize(width:min(h*1.4,h*texture.size().width/texture.size().height),height:h)
        body.anchorPoint=parts==nil ? pt(0.85,0.82):pt(0.823,0.926)
        for limb in [arm,leg,rearLeg]{limb.isHidden = !articulated}
        rightArm.isHidden=parts?.coat==nil
        sack.texture=parts?.sack ?? Self.standardSack
        sack.isHidden=rightArm.isHidden
        if let core=parts?.coat ?? parts?.core {
            body.texture=core;body.anchorPoint = .zero
            body.size=CGSize(width:64*core.size().width/core.size().height,height:64)
            body.position=pt(-59,-71)
            if parts?.coat != nil {
                body.size=CGSize(width:54,height:52);body.position=pt(-50.5,-72)
            }
            arm.useGlove(from:texture);rightArm.useGlove(from:texture)
        } else {body.position = .zero}
        for (node,tex) in [(front,parts?.front),(profile,parts?.profile)] {
            node.texture=tex;node.isHidden=tex==nil
            if let tex {
                node.anchorPoint=pt(0.55,0.06)
                node.size=CGSize(width:47*tex.size().width/tex.size().height,height:47)
            }
        }
        neck.position=relativePoint(pt(0.55,0.622))
        body.warpGeometry=nil
    }
    /// Unit coordinates measured on the rig artwork, with the palm as its origin.
    private func relativePoint(_ uv:CGPoint)->CGPoint {
        if articulated {return pt((uv.x-0.823)*79,(uv.y-0.926)*96)}
        return pt((uv.x-body.anchorPoint.x)*body.size.width,(uv.y-body.anchorPoint.y)*body.size.height)
    }
    func restart(at time:CGFloat) {
        start=time;asked=nil;tossStart=nil;queuedTosses=0;bagInFront=false
        sack.pose(at:-1,inFront:false);gifts.reset();hideDialogue()
    }
    func interact(at time:CGFloat) {
        if waiting {
            asked=time;waiting=false;question.isHidden=true;speech.isHidden=false
        } else if seated {
            if tossStart==nil {gifts.reset();tossStart=time}
            else {queuedTosses+=1}
        }
    }
    func hideDialogue() {
        waiting=false;seated=false
        question.isHidden=true;speech.isHidden=true;decision.isHidden=true
    }
    private func turnHead(_ turn:CGFloat,sideView:CGFloat,speed:CGFloat) {
        guard parts != nil else {
            body.texture=sideView>0.5 ? puzzled ?? neutral:neutral
            return
        }
        // Cross the centre in profile so the gaze travels directly between the two sides.
        // Use one opaque head at a time; overlapping translucent faces reveal the sleeve.
        front.alpha=sideView<0.5 ? 1:0
        profile.alpha=1-front.alpha
        profile.xScale=(turn<0 ? -1:1)*(0.95+0.05*abs(turn))
        blur.floatValue=Float(min(0.062,abs(speed)*0.018))
        crossing.floatValue=Float((1-ease(abs(turn)/0.085))*0.5)
        if abs(speed)>0.06 {
            if profile.shader !== turnShader {profile.shader=turnShader}
        } else if profile.shader === turnShader {profile.shader=body.shader}
        neck.zRotation = -zRotation*0.72-0.13*turn
        neck.position=relativePoint(pt(0.535+0.047*turn,0.67))
    }
    func illuminate(from lamp:TreeLamp) {
        let level=isHidden ? 0:lamp.light(at:lamp.convert(relativePoint(pt(0.53,0.65)),from:self))
        lampLevel.floatValue=Float(level)
        let shader:SKShader?=level>0.001 ? warmShader:nil
        if body.shader !== shader {body.shader=shader;front.shader=shader}
        if profile.shader !== turnShader && profile.shader !== shader {profile.shader=shader}
    }
    func descend(in size:CGSize,time:CGFloat,weather:WinterWeather) {
        let t=time-start,reply=time-(asked ?? (start+17.35))
        let slideTime=reply-Self.firstLineDuration-Self.secondLineDuration
        let progress=clamp((slideTime-0.48)/(Self.slideDuration-0.48)),travel=ease(progress)
        let seatedTime=slideTime-Self.slideDuration
        seated=seatedTime>=0
        func point(_ u:CGFloat)->CGPoint {
            VisitorCable.point(u,size:size,reveal:reveal,sway:sway)
        }
        let bounce=max(0,t-0.93)
        reveal=(ease((t-0.12)/0.81)+0.09*sin(bounce*9)*exp(-3.7*bounce))
        sway=sin(time*1.55)*1.7+6*sin(bounce*6)*exp(-1.45*bounce)
        isHidden=t<1.5
        waiting=t>=10.85 && reply<0 && asked==nil
        question.isHidden = !waiting
        speech.isHidden=reply<0 || reply>=Self.firstLineDuration
        decision.isHidden=reply<Self.firstLineDuration || slideTime>=0
        guard !isHidden else{return}

        let down=ease((t-1.5)/5.3)
        let sole=relativePoint(parts==nil ? pt(0.8,0.18):pt(0.835,0.147))
        let span=hypot(sole.x,sole.y)
        // Use actual points on this screen’s cable for both the hanging grip
        // and the seated pose. The seat bone arrives at the very bottom of the U.
        func station(from start:CGFloat,toward end:CGFloat,distance:CGFloat)->CGFloat {
            let a=point(start)
            var near=start,far=end
            for _ in 0..<12 {
                let mid=(near+far)/2,p=point(mid)
                if hypot(p.x-a.x,p.y-a.y)<distance {near=mid}else{far=mid}
            }
            return (near+far)/2
        }
        let descending=VisitorCable.stop*down
        let leftFoot=station(from:descending,toward:0.5,distance:span)
        let a=point(descending),b=point(leftFoot)
        let hanging=atan2(b.y-a.y,b.x-a.x)-atan2(sole.y,sole.x)
        let seat=articulated ? pt(-22,-68):pt(body.frame.midX,body.frame.minY+6)
        let weight=ease((progress-0.20)/0.38)
        let swing=sin(1.8*max(0,seatedTime))
        zRotation=blend(hanging,0.035,travel)+0.022*swing
        let cs=cos(zRotation),sn=sin(zRotation)
        let bootU=blend(leftFoot,0.5,travel),support=point(bootU)
        // Start with the feet bearing weight, then let the seat take over on the
        // same moving piece of cable. Both anchors coincide with their entry poses.
        let hipOffset=pt(a.x+cos(hanging)*seat.x-sin(hanging)*seat.y-b.x,
                         a.y+sin(hanging)*seat.x+cos(hanging)*seat.y-b.y)
        position=pt(support.x+hipOffset.x*(1-weight)-(cs*seat.x-sn*seat.y),
                    support.y+hipOffset.y*(1-weight)-(sn*seat.x+cs*seat.y))
        func local(_ u:CGFloat)->CGPoint {
            let p=point(u),dx=p.x-position.x,dy=p.y-position.y
            return pt(dx*cs+dy*sn,-dx*sn+dy*cs)
        }
        let shoulder=pt(-8,-24),rest=pt(0,-54)
        // The release is a body-local gesture, finished before the slide starts.
        // Sample the hanging pose only; the free hand has no target on the moving wire.
        let loosen=ease(slideTime/0.16),lower=ease((slideTime-0.05)/0.43)
        var hand=rest
        contact.alpha=0
        if lower<1 {
            var upper=station(from:descending,toward:0,distance:17),near=descending
            for _ in 0..<10 {
                let h=local(upper)
                if hypot(h.x-shoulder.x,h.y-shoulder.y)<=arm.maxReach {break}
                let mid=(upper+near)/2,p=local(mid)
                if hypot(p.x-shoulder.x,p.y-shoulder.y)>arm.maxReach {upper=mid} else {near=mid}
            }
            let start=local(upper)
            hand=between(start,rest,lower)
            hand.x+=10*arc(lower)
            drawContact(from:upper,to:leftFoot,local:local);contact.alpha=1-loosen
        }
        if weight>=0.70 {
            let left=station(from:bootU,toward:0,distance:19),right=station(from:bootU,toward:1,distance:18)
            drawContact(from:left,to:right,local:local);contact.alpha=ease((weight-0.70)/0.30)
        }
        let foot=local(bootU),kick=sin(2.0*max(0,seatedTime))
        let farRelease=ease((progress-0.15)/0.39),nearRelease=ease((progress-0.32)/0.42)
        let farFoot=between(pt(foot.x+3,foot.y+4),pt(6-2.5*kick,-79+2*kick),farRelease)
        let nearFoot=between(pt(foot.x-2,foot.y-2),pt(-10+4*kick,-86-kick),nearRelease)
        let leanLeft=ease((t-6.58)/0.92)
        let u=clamp((t-8.04)/0.84),scan=ease(u)
        let l=clamp((t-6.58)/0.92)
        let tossTime=tossStart.map{time-$0} ?? -1
        let preparation=bagInFront ? 0:GiftSack.preparation
        let giftTime=tossTime-preparation
        let bagTime=bagInFront ? -1:tossTime
        sack.pose(at:bagTime,inFront:bagInFront)
        sack.isHidden=sack.texture==nil || (parts?.coat==nil && !bagInFront && bagTime<0.36)
        let glance=clamp((bagTime-0.02)/0.28),returning=clamp((bagTime-0.63)/0.47)
        let speed=12*u*(1-u)/0.84-0.76*6*l*(1-l)/0.92-12*glance*(1-glance)/0.38+12*returning*(1-returning)/0.57
        let tuck=ease(glance)*(1-ease(returning))
        let smile=ease((progress-0.84)/0.16)
        turnHead(blend(-0.24-0.76*leanLeft,1,scan)-2*tuck,sideView:ease((t-1.5)/0.32)*(1-smile*(1-tuck)),speed:speed)
        var rightHand=sack.position
        let hold=bagInFront ? 1:ease((tossTime-0.85)/0.47)
        if seated {
            hand=between(rest,sack.leftRim,hold)
            rightHand=between(sack.position,sack.rightRim,bagInFront ? 1:ease((tossTime-1.23)/0.58))
            let lookDown=max(hold*0.5,ease(giftTime/0.40)*(1-ease((giftTime-1.40)/0.40)))
            neck.zRotation+=0.20*tuck-0.10*smile-0.13*lookDown
            neck.position.x+=2*tuck
            neck.position.y-=1.7*tuck+2.5*lookDown
            if tossStart != nil && giftTime>=0 {
                rightHand=gifts.scatter(at:giftTime,from:sack,into:weather,stage:size)
                if giftTime>=SackGifts.duration {
                    bagInFront=true;tossStart=nil
                    if queuedTosses>0 {queuedTosses-=1;gifts.reset();tossStart=time}
                }
            }
        }
        if articulated {
            let legacyCarry=rightArm.isHidden && seated && tossTime>=0
            arm.pose(root:shoulder,grip:legacyCarry ? rightHand:hand,relaxed:loosen*(1-hold),lowerElbow:lower)
            if !rightArm.isHidden {
                rightArm.zPosition=giftTime>0.18 && giftTime<0.55 ? 0.34:0.56
                rightArm.pose(root:pt(-34,-28),grip:rightHand,lowerElbow:1)
            }
            rearLeg.pose(root:pt(-9,-56),grip:farFoot)
            leg.pose(root:pt(-22,-58),grip:nearFoot)
        }

        let top=parts==nil ? pt(-20,body.frame.maxY):neck.position
        let badge=pt(top.x-4,top.y+(parts==nil ? 14:54))
        question.position=badge;speech.position=badge;decision.position=badge
        // Keep the longer reply within the desktop even on a narrow display.
        let badgeX=position.x+cs*badge.x-sn*badge.y
        let adjust=min(max(99,badgeX),max(99,size.width-99))-badgeX
        decision.position.x+=cs*adjust;decision.position.y-=sn*adjust
        question.zRotation = -zRotation;speech.zRotation = -zRotation;decision.zRotation = -zRotation
    }
    private func drawContact(from hand:CGFloat,to feet:CGFloat,local:(CGFloat)->CGPoint) {
        contact.isHidden=parts==nil
        guard !contact.isHidden else{return}
        // Expose the same cable between the front fingers and insteps. Its ends
        // pass behind the painted knuckles and the nearer foot.
        let a=blend(hand,feet,0.068),b=blend(hand,feet,0.88)
        let p=local(a),q=local(b),m=local((a+b)/2),path=CGMutablePath()
        path.move(to:p);path.addQuadCurve(to:q,control:pt(2*m.x-(p.x+q.x)/2,2*m.y-(p.y+q.y)/2))
        contact.strokeColor=tint(HolidaySettings.shared.garlandStyle.cord);contact.path=path
    }
    var touchBounds:CGRect {
        // Only visible character and dialogue contribute. The long suspended cable is click-through.
        var bounds=body.frame
        if parts != nil {bounds=bounds.union(neck.calculateAccumulatedFrame())}
        if articulated {for limb in [arm,leg,rearLeg]{bounds=bounds.union(limb.poseBounds)}}
        if !rightArm.isHidden {bounds=bounds.union(rightArm.poseBounds)}
        if !sack.isHidden {bounds=bounds.union(sack.frame)}
        if !question.isHidden {bounds=bounds.union(question.calculateAccumulatedFrame())}
        if !speech.isHidden {bounds=bounds.union(speech.calculateAccumulatedFrame())}
        let transform=CGAffineTransform(translationX:position.x,y:position.y).rotated(by:zRotation)
        return bounds.applying(transform).insetBy(dx:-2,dy:-2)
    }
}
