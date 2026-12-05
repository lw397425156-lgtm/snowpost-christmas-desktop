import SpriteKit

enum GarlandStyle:Int,CaseIterable {
    case glass,stars,beads,bulbs,bows,flags,holly
    var name:String {["玻璃球灯","星星珍珠","圣诞彩珠","复古小灯","丝绒蝴蝶结","节日彩旗","冬青红果"][rawValue]}
    var cord:Int {
        switch self {
        case .stars,.beads,.flags:return 0xd7a557
        case .bows:return 0xbc2641
        case .glass,.holly,.bulbs:return 0x29644c
        }
    }
    func diameter(at i:Int,large:CGFloat)->CGFloat {
        switch self {
        case .glass:return GlassLights.diameter(at:i,large:large)
        case .stars,.beads:return large*(i.isMultiple(of:2) ? 1.12:0.58)
        default:return large*1.12
        }
    }
    private func image(_ color:Int,index:Int)->NSImage {
        NSImage(size:CGSize(width:72,height:72),flipped:false){_ in
            let ivory=0xffe8ae
            func star(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ fill:Int) {
                poly((0..<10).map { i in
                    let a=CGFloat(i)*CGFloat.pi/5 + .pi/2,rad=i.isMultiple(of:2) ? r:r*0.48
                    return pt(x+rad*cos(a),y+rad*sin(a))
                },fill)
            }
            func pearl(_ fill:Int) {
                let circle=NSBezierPath(ovalIn:CGRect(x:19,y:38,width:34,height:34))
                NSGradient(colors:[.white,tint(fill),tint(fill).blended(withFraction:0.26,of:.black)!])?
                    .draw(fromCenter:pt(30,61),radius:0,toCenter:pt(37,54),radius:20,options:[])
                // Drawing is clipped by the caller to the bead.
                tint(fill).withAlphaComponent(0.7).setStroke();circle.lineWidth=1;circle.stroke()
            }
            func bead(_ fill:Int){
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(ovalIn:CGRect(x:19,y:38,width:34,height:34)).addClip()
                pearl(fill);NSGraphicsContext.restoreGraphicsState()
            }
            switch self {
            case .glass:break
            case .stars:
                if index.isMultiple(of:2) {
                    poly([pt(36,57),pt(36,49)],0xd3a44e,stroke:3)
                    star(36,34,19,0xffb728);poly([pt(36,50),pt(36,34),pt(24,38)],ivory)
                } else {bead(ivory)}
            case .beads:bead(color)
            case .bulbs:
                rect(32,46,8,12,1.5,0x1b5439)
                let bulb=NSBezierPath();bulb.move(to:pt(36,49))
                bulb.curve(to:pt(36,13),controlPoint1:pt(49,46),controlPoint2:pt(49,25))
                bulb.curve(to:pt(36,49),controlPoint1:pt(23,25),controlPoint2:pt(23,46))
                NSGradient(colors:[tint(color),.white,tint(color)])?.draw(in:bulb,angle:25)
            case .bows:
                poly([pt(35,47),pt(23,20),pt(30,23),pt(33,19),pt(39,46)],0xb01a36)
                poly([pt(36,47),pt(50,21),pt(43,23),pt(40,19),pt(32,46)],color)
                for side:CGFloat in [-1,1] {
                    let loop=NSBezierPath();loop.move(to:pt(36,48))
                    loop.curve(to:pt(36+21*side,55),controlPoint1:pt(36+8*side,55),controlPoint2:pt(36+20*side,64))
                    loop.curve(to:pt(36,47),controlPoint1:pt(36+25*side,34),controlPoint2:pt(36+11*side,38))
                    NSGradient(colors:[tint(0xb8203a),tint(color),tint(0xff9d9d)])?.draw(in:loop,angle:90)
                }
                oval(31,43,10,10,0xffae4d)
            case .flags:
                poly([pt(18,55),pt(54,55),pt(38,16)],color)
                poly([pt(18,55),pt(54,55),pt(52,51),pt(20,51)],ivory)
                if index.isMultiple(of:2){star(36,40,5,ivory)}else{oval(32,36,6,6,ivory)}
            case .holly:
                for side:CGFloat in [-1,1] {
                    poly([pt(36,50),pt(36+10*side,60),pt(36+12*side,56),pt(36+25*side,61),pt(36+21*side,50),pt(36+25*side,46),pt(36+11*side,44),pt(36+12*side,40)],side==1 ? 0x23824a:0x117447)
                    poly([pt(36,50),pt(36+19*side,55)],0xb3c96e,stroke:1.5)
                }
                for (x,y) in [(29,42),(37,44),(34,37)]{oval(CGFloat(x),CGFloat(y),9,9,0xd92442)}
            }
            return true
        }
    }
    private static let artwork = allCases.map { style in
        style == .glass ? GlassLights.images:GlassLights.colors.map { row in
            row.enumerated().map{style.image($0.element,index:$0.offset)}
        }
    }
    private static let atlas=artwork.map{$0.map{$0.map{SKTexture(image:$0)}}}
    func images(palette:Int)->[NSImage]{Self.artwork[rawValue][max(0,min(3,palette))]}
    func textures(palette:Int)->[SKTexture]{Self.atlas[rawValue][max(0,min(3,palette))]}
}
