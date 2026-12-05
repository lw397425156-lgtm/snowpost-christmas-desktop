import SpriteKit

/// The shade and the projection share a pivot. The pool stays on the floor.
final class TreeLamp: SKNode {
    private let pendant = SKNode(), projection = SKNode()
    private let cord = SKSpriteNode(color:tint(0xc1baa0),size:CGSize(width:1.4,height:1))
    private let shade = sprite(TreeLampArt.shade,32,26)
    private let bulbGlow = sprite(TreeLampArt.glow,48,48)
    private let pool = sprite(TreeLampArt.glow,1,1)
    private let haze = sprite(TreeLampArt.haze,1,1)
    private let dust = TreeLampArt.stars.map { sprite($0,1,1) }
    private let pullLine = SKSpriteNode(color:tint(0xe2bf73),size:CGSize(width:1.2,height:11))
    private let bead = SKShapeNode(ellipseOf:CGSize(width:5,height:6))
    private var pressedY:CGFloat?, latched=false, extensionY:CGFloat=0
    private var pullDepth:CGFloat=0, pullVelocity:CGFloat=0
    private var previous:CGFloat?, angle:CGFloat=0, halfWidth:CGFloat=0, length:CGFloat=0
    private(set) var lit=false, brightness:CGFloat=0

    override init() {
        super.init()
        addChild(pool);addChild(pendant)
        for node in [cord,projection,bulbGlow,shade,pullLine,bead] {pendant.addChild(node)}
        cord.anchorPoint=pt(0.5,1)
        pullLine.anchorPoint=pt(0.5,1)
        bead.fillColor=tint(0xf7da86);bead.strokeColor=tint(0x866233);bead.lineWidth=0.8
        for node in [haze]+dust {node.anchorPoint=pt(0.5,1);projection.addChild(node)}
        projection.isHidden=true;pool.isHidden=true
    }
    required init?(coder:NSCoder){fatalError()}

    func grab(_ p:CGPoint) {pressedY=p.y;latched=false;pullDepth=10}
    private func click() {
        guard pressedY != nil else {return}
        if !latched {lit.toggle()}
        rebound()
    }
    func pull(_ p:CGPoint,ended:Bool) {
        guard let start=pressedY else {return}
        let travel=max(0,start-p.y)
        pullDepth=min(24,10+travel*0.65)
        if travel>=10 && !latched {lit.toggle();latched=true}
        if ended {
            if latched {rebound()} else {release()}
        }
    }
    private func rebound() {
        // A quick click or flick can start and end between render frames.
        pullVelocity=max(pullVelocity,430*clamp(1-extensionY/10))
        release()
    }
    func release() {pressedY=nil;latched=false;pullDepth=0}

    func registerTargets(_ targets:Targets?,in visible:CGRect) {
        guard !isHidden,let targets else {return}
        let wire=CGRect(x:-7,y:-cord.size.height,width:14,height:cord.size.height)
        let transform=CGAffineTransform(translationX:pendant.position.x,y:pendant.position.y).rotated(by:angle)
        for (part,rect) in [(cord as SKNode,wire.applying(transform)),(self as SKNode,handleBounds)] {
            targets.object(part,rect:rect.intersection(visible),click:{[weak self] in self?.click()},
                           grab:{[weak self] p in self?.grab(p)},drag:{[weak self] p,end in self?.pull(p,ended:end)})
        }
    }

    var handleBounds:CGRect {
        let box=CGRect(x:-19,y:bead.position.y-6,width:38,height:shade.position.y+15-bead.position.y+6)
        return box.applying(CGAffineTransform(translationX:pendant.position.x,y:pendant.position.y).rotated(by:angle))
    }
    func light(at point:CGPoint)->CGFloat {
        guard brightness>0,length>0 else {return 0}
        let local=projection.convert(point,from:self), down = -local.y
        guard down>0,down<=length else {return 0}
        let radius=halfWidth*down/length
        // The finite shade casts soft spill beyond the visible dust, especially near the bulb.
        return brightness*(1-ease((abs(local.x)-radius*0.70)/(30+radius*0.65)))
    }

    func update(size:CGSize,menu:CGFloat,reveal:CGFloat,wind:CGFloat,time:CGFloat) {
        let dt=min(0.08,max(0,time-(previous ?? time)));previous=time
        // Exact damped spring, including overshoot, for both clicks and real drags.
        let offset=extensionY-pullDepth, decay=exp(-9*dt)
        let c=cos(23*dt),s=sin(23*dt), b=(pullVelocity+9*offset)/23
        extensionY=pullDepth+decay*(offset*c+b*s)
        pullVelocity=decay*(pullVelocity*c-(23*offset+9*b)*s)
        let breeze=min(1,max(-1,wind))
        let target=breeze*(0.026+0.009*sin(time*1.7)+0.004*sin(time*2.9))
        angle+=(target-angle)*(1-exp(-dt*3.5))
        brightness+=(CGFloat(lit ? 1:0)-brightness)*(1-exp(-dt*(lit ? 6.8:8)))
        if brightness<0.001 && !lit {brightness=0}
        alpha=ease(reveal)
        isHidden=alpha<0.01
        if isHidden {release();return}

        let stop=VisitorCable.point(VisitorCable.stop,size:size,reveal:1,sway:0)
        let seat=VisitorCable.point(0.5,size:size,reveal:1,sway:0)
        pendant.position=pt(blend(stop.x,seat.x,0.48)-8,size.height+3)
        pendant.zRotation=angle
        let drop=menu+min(51,max(32,size.height*0.055))+extensionY*0.30
        cord.size.height=drop
        shade.position=pt(0,-drop-2)
        projection.position=pt(0,shade.position.y-8)
        bulbGlow.position=projection.position
        bulbGlow.alpha=0.045+brightness*0.82
        pullLine.position=pt(9,shade.position.y-3)
        pullLine.size.height=11+extensionY*0.7
        bead.position=pt(9,pullLine.position.y-pullLine.size.height)

        projection.isHidden=brightness==0;pool.isHidden=projection.isHidden
        guard brightness>0 else {return}
        let source=convert(projection.position,from:pendant)
        length=max(1,source.y/cos(angle))
        let spread=min(0.39,max(0.24,(size.width*0.034+36)/max(1,size.height*0.32)))
        halfWidth=length*spread
        let footprint=CGSize(width:halfWidth*2,height:length)
        haze.size=footprint
        for (i,layer) in dust.enumerated() {
            layer.size=footprint
            layer.alpha=0.79+0.21*sin(time*(1.45+CGFloat(i)*0.34)+CGFloat(i)*2.1)
        }
        projection.alpha=brightness
        pool.position=pt(source.x+sin(angle)*length,3)
        pool.size=CGSize(width:halfWidth*2.3,height:min(48,length*0.07))
        pool.alpha=brightness*0.42
    }
}

private enum TreeLampArt {
    static let shade=picture(32,26){
        rect(13.8,18,4.4,7,1.7,0x94744e)
        oval(12,3.5,8,11,0xffdfa0)
        oval(14,5,4,7,0xfff3ca)
        let cap=NSBezierPath()
        cap.move(to:pt(2,11));cap.curve(to:pt(16,21),controlPoint1:pt(4,18),controlPoint2:pt(9,21))
        cap.curve(to:pt(30,11),controlPoint1:pt(24,21),controlPoint2:pt(28,17))
        cap.close();tint(0xfff1ce).setFill();cap.fill()
        tint(0xad8e62).setStroke();cap.lineWidth=0.85;cap.stroke()
        rect(1.5,9.5,29,2.3,1.1,0xe8ca8c);rect(9,17,7,1.6,0.8,0xfffcf2)
    }
    static let glow=picture(80,80){
        NSGradient(colors:[tint(0xffdd81,0.75),tint(0xffdf99,0.32),tint(0xffd285,0)])?
            .draw(fromCenter:pt(40,40),radius:0,toCenter:pt(40,40),radius:40,options:[])
    }
    static let haze=picture(240,540){
        let wash=NSGradient(colors:[tint(0xffe2a1,0),tint(0xffdc92,0.082),tint(0xffefbd,0.16),tint(0xffdc92,0.082),tint(0xffe2a1,0)])
        for y in stride(from:0,to:540,by:2) {
            let d=1-CGFloat(y)/540,w=1+119*d
            wash?.draw(in:CGRect(x:120-w,y:CGFloat(y),width:w*2,height:2),angle:0)
        }
    }
    static let stars:[SKTexture]=(0..<3).map { layer in
        picture(240,540) {
            // Stable point positions keep the outline still while groups of lights twinkle.
            var seed=UInt32(91827+layer*373)
            func rand()->CGFloat {
                seed=1664525 &* seed &+ 1013904223
                return CGFloat(seed)/4294967296
            }
            let colors=[0xffeaa0,0xffe5a3,0xfff8cf,0xacf196,0x90ecbb,0xe6bd6f,0xff9893,0x9fd6ff]
            for i in 0..<328 {
                let d=0.012+0.974*pow(rand(),0.90)
                let bough=0.85+0.15*(d*5.4).truncatingRemainder(dividingBy:1)
                let w=d*114*bough
                let cross=i.isMultiple(of:3) ? sin(d*9.2 * .pi+0.8)+(rand()-0.5)*0.23 : (rand()*2-1)
                let x=120+w*cross,y=(1-d)*540
                let r=0.50+pow(rand(),3)*1.38
                let color=tint(colors[Int(rand()*CGFloat(colors.count))])
                func dot(_ radius:CGFloat,_ alpha:CGFloat) {
                    color.withAlphaComponent(alpha).setFill()
                    NSBezierPath(ovalIn:CGRect(x:x-radius,y:y-radius,width:2*radius,height:2*radius)).fill()
                }
                dot(r*2.35,0.12);dot(r*1.35,0.32);dot(r,0.84)
                if i.isMultiple(of:21) {
                    poly([pt(x,y+r*2.6),pt(x+r*0.48,y+r*0.42),pt(x+r*2.0,y),pt(x+r*0.45,y-r*0.35),pt(x,y-r*2.6),pt(x-r*0.42,y-r*0.4),pt(x-r*2.0,y),pt(x-r*0.42,y+r*0.42)],0xfff4c5)
                }
            }
        }
    }
}
