import SpriteKit

/// Solve the elbow or knee between two anchors, then bend one continuous sleeve
/// or leg around that joint. The coat, belly and gift sack are separate rigid art.
final class ClimbingLimb:SKNode {
    private let skin=SKSpriteNode(),tip=SKSpriteNode()
    private(set) var poseBounds=CGRect.zero
    var maxReach:CGFloat {upper+lower-0.5}
    private let mirroredElbow:Bool
    private var palm:SKSpriteNode?
    var wristPosition:CGPoint {tip.position}
    let isArm:Bool
    private let upper:CGFloat,lower:CGFloat,thickness:CGFloat
    private static func material(arm:Bool,far:Bool)->SKTexture {
        picture(96,32){
            let path=NSBezierPath(roundedRect:CGRect(x:0.5,y:0.5,width:95,height:31),xRadius:14,yRadius:15)
            let colors=arm ? [0x811329,0xba1827,0xe33232,0xf1433a,0xd82c28] : (far ? [0xb27819,0xe29c16,0xf8bb2a,0xf7c13b] : [0xc48012,0xeca110,0xffbd19,0xffce31,0xffc427])
            NSGradient(colors:colors.map{tint($0)})?.draw(in:path,angle:90)
        }
    }
    private static let toes=picture(24,19){
        let pad=NSBezierPath(ovalIn:CGRect(x:1,y:1,width:22,height:17))
        NSGradient(colors:[tint(0xae773d),tint(0xe1ac69),tint(0xfacb8a)])?.draw(in:pad,angle:72)
        for i in 0..<2 {
            let line=NSBezierPath(),y=CGFloat(i)*4+6
            line.move(to:pt(14,y));line.curve(to:pt(21,y+1),controlPoint1:pt(17,y+1.8),controlPoint2:pt(20,y+2))
            tint(0xb97e46,0.85).setStroke();line.lineWidth=0.9;line.lineCapStyle = .round;line.stroke()
        }
    }
    init(arm:Bool=false,far:Bool=false,mirroredElbow:Bool=false){
        self.mirroredElbow=mirroredElbow
        isArm=arm;upper=arm ? 22:17;lower=arm ? 21:19;thickness=arm ? 6.5:(far ? 5.4:7.4)
        super.init();skin.texture=Self.material(arm:arm,far:far)
        skin.anchorPoint = .zero;skin.size=CGSize(width:64,height:64);addChild(skin);addChild(tip)
        if !arm {tip.texture=Self.toes;tip.size=CGSize(width:far ? 11:14,height:far ? 9:11)}
    }
    required init?(coder:NSCoder){fatalError()}
    func useGlove(from texture:SKTexture) {
        tip.texture=SKTexture(rect:CGRect(x:0.739,y:0.79,width:0.217,height:0.21),in:texture)
        tip.size=CGSize(width:15.4,height:18);tip.anchorPoint=pt(0.50,0.69)
    }
    func enableOpenPalm() {
        let texture=picture(24,27) {
            let hand=NSBezierPath()
            hand.move(to:pt(7,5));hand.curve(to:pt(4,16),controlPoint1:pt(4,9),controlPoint2:pt(4,12))
            hand.curve(to:pt(7,20),controlPoint1:pt(3,22),controlPoint2:pt(5,23))
            hand.curve(to:pt(11,24),controlPoint1:pt(7,25),controlPoint2:pt(9,26))
            hand.curve(to:pt(15,24),controlPoint1:pt(12,27),controlPoint2:pt(14,27))
            hand.curve(to:pt(18,17),controlPoint1:pt(19,26),controlPoint2:pt(19,21))
            hand.curve(to:pt(21,15),controlPoint1:pt(21,21),controlPoint2:pt(24,18))
            hand.curve(to:pt(15,5),controlPoint1:pt(20,11),controlPoint2:pt(17,7));hand.close()
            NSGradient(colors:[tint(0xb97e43),tint(0xe0a65e),tint(0xf7c789)])?.draw(in:hand,angle:72)
            rect(5,2,12,6,3,0xffefdf)
        }
        let open=sprite(texture,13.8,16.4);open.anchorPoint=pt(0.50,0.60)
        addChild(open);open.alpha=0;palm=open
    }
    func pose(root:CGPoint,grip target:CGPoint,relaxed:CGFloat=0,lowerElbow:CGFloat=0) {
        let dx=target.x-root.x,dy=target.y-root.y,length=hypot(dx,dy)
        let ux=length>0.001 ? dx/length:0,uy=length>0.001 ? dy/length : -1
        let dist=min(maxReach,max(isArm ? 11:15,length))
        let grip=pt(root.x+ux*dist,root.y+uy*dist)
        let along=min(dist,(dist*dist+upper*upper-lower*lower)/(2*dist))
        let bend=sqrt(max(0,upper*upper-along*along))*(isArm && !mirroredElbow ? -1:1)
        let solved=pt(root.x+ux*along-uy*bend,root.y+uy*along+ux*bend)
        // With the forearm in front of the belly, the upper arm hangs at the side.
        let side:CGFloat=mirroredElbow ? -1:1
        let tucked=pt(root.x+0.33*(grip.x-root.x)+side*9,root.y+min(-8,0.5*(grip.y-root.y)-5))
        let joint=between(solved,tucked,lowerElbow)
        let before=between(root,joint,0.70),after=between(joint,grip,0.30)
        func spine(_ t:CGFloat)->CGPoint {
            if t<0.35 {return between(root,before,t/0.35)}
            if t>0.65 {return between(after,grip,(t-0.65)/0.35)}
            let u=(t-0.35)/0.30
            return between(between(before,joint,u),between(joint,after,u),u)
        }
        // Only this limb's material bends. Its width is measured perpendicular
        // to the local bone, keeping the joint round throughout a climbing stride.
        var points=[SIMD2<Float>](repeating:.zero,count:34)
        for i in 0...16 {
            let t=CGFloat(i)/16,c=spine(t),a=spine(max(0,t-0.015)),b=spine(min(1,t+0.015))
            let len=max(0.001,hypot(b.x-a.x,b.y-a.y)),radius=thickness*blend(1.22,0.75,ease(t))
            let nx=(a.y-b.y)/len*radius,ny=(b.x-a.x)/len*radius
            points[i]=SIMD2(Float((c.x-nx)/64),Float((c.y-ny)/64))
            points[i+17]=SIMD2(Float((c.x+nx)/64),Float((c.y+ny)/64))
        }
        skin.warpGeometry=SKWarpGeometryGrid(columns:16,rows:1,destinationPositions:points)
        poseBounds=CGRect(origin:root,size:.zero).union(CGRect(origin:joint,size:.zero)).union(CGRect(origin:grip,size:.zero)).insetBy(dx:-9,dy:-10)
        tip.position=grip;tip.zRotation=isArm ? atan2(grip.y-joint.y,grip.x-joint.x) - .pi/2:0.16*uy
        if let palm {palm.position=tip.position;palm.zRotation=tip.zRotation
            palm.alpha=relaxed;tip.alpha=1-relaxed
        }
    }
}
