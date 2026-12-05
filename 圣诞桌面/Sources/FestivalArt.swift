import AppKit
import SpriteKit

enum WinterArt {
    static let flake=picture(32,32){
        for i in 0..<6 {
            let a=CGFloat(i)*CGFloat.pi/3
            func branch(_ r:CGFloat,_ s:CGFloat=0)->CGPoint {pt(16+cos(a)*r-sin(a)*s,16+sin(a)*r+cos(a)*s)}
            poly([branch(0),branch(14)],0xf2faff,stroke:1.65)
            for j in [-1.0,1.0]{poly([branch(7),branch(11,4*j)],0xe5f6ff,stroke:1.45)}
        }
    }
    static let crumb=picture(16,14){
        poly([pt(1,5),pt(5,12),pt(10,14),pt(15,10),pt(13,3),pt(6,1)],0xe6f3f8)
        poly([pt(1,5),pt(6,1),pt(13,3),pt(15,10),pt(9,7)],0xb5d4e4)
        poly([pt(5,12),pt(10,14),pt(15,10),pt(9,9)],0xffffff)
    }
    static let orb=picture(36,36){
        let ball=NSBezierPath(ovalIn:CGRect(x:1,y:1,width:34,height:34))
        NSGradient(colors:[tint(0xffffff),tint(0xf2f8fc),tint(0xb9d5e6),tint(0x8eafc0)])?.draw(in:ball,relativeCenterPosition:pt(-0.35,0.42))
        oval(8,23,7,4,0xffffff)
    }
    static let tree=picture(80,103){
        rect(36,1,10,28,2,0x805436)
        for (j,half) in [33,27,20].enumerated(){
            let yy=CGFloat(j)*19+9,w=CGFloat(half)
            poly([pt(40,yy+47),pt(40-w,yy+5),pt(39-w*0.55,yy+6),pt(38,yy),pt(42+w*0.5,yy+5),pt(41+w,yy+3)],j==1 ? 0x008746:0x005c34)
            poly([pt(40,yy+47),pt(40-w*0.64,yy+20),pt(38,yy+24),pt(43,yy+20),pt(40+w*0.46,yy+22)],0xe4f1e9)
            let wire=NSBezierPath()
            wire.move(to:pt(40-w*0.70,yy+19))
            wire.curve(to:pt(40+w*0.65,yy+16),controlPoint1:pt(40-w*0.35,yy+9),controlPoint2:pt(40+w*0.27,yy+9))
            tint(0xf6ba2e).setStroke();wire.lineWidth=1.6;wire.stroke()
            for (i,fraction) in [-0.55,0.02,0.52].enumerated() {
                let x=40+w*CGFloat(fraction),y=yy+(i==1 ? 10:13)
                rect(x-1.3,y+3,2.6,2.6,0.4,0xffd76a)
                oval(x-3.7,y-3.8,7.4,7.6,[0xf31a3e,0xffb800,0xf73848][(i+j)%3])
                oval(x-2.4,y+0.8,2,1.5,0xfff5d3)
            }
        }
        var star=[CGPoint]();for i in 0..<10{let a=CGFloat.pi/2+CGFloat(i)*CGFloat.pi/5,r:CGFloat=i%2==0 ? 9:4;star.append(pt(40+r*cos(a),94+r*sin(a)))}
        let center=pt(40,94)
        NSGradient(colors:[tint(0xffb415,0.85),tint(0xffc01c,0)])?
            .draw(fromCenter:center,radius:1,toCenter:center,radius:10,options:[])
        poly(star,0xffcb18)
        poly([pt(40,101),pt(40,94),pt(36,92)],0xfff5ac)
        rect(16,1,13,9,1.4,0xdc1235);rect(21,1,3,9,0.5,0xffcc39)
        rect(49,1,11,7,1.2,0xffbd25);rect(53,1,2.6,7,0.4,0xd21f35)
    }
    static let plow=picture(84,46){
        rect(23,10,57,13,4,0xf48c08);rect(39,20,26,19,4,0xffb427);rect(42,24,17,13,2,0x79a8aa)
        rect(37,37,29,4,2,0x4e746c);rect(67,19,9,8,2,0xffdf66)
        poly([pt(26,14),pt(14,12),pt(9,6)],0x456264,stroke:4)
        poly([pt(14,22),pt(9,15),pt(8,8),pt(2,6),pt(4,3),pt(17,5),pt(20,18)],0x8ba8aa)
        poly([pt(13,22),pt(8,14),pt(2,6)],0xe2eddf,stroke:2)
        for x in [29,64]{oval(CGFloat(x)-7,3,16,16,0x2a4448);oval(CGFloat(x)-3,7,8,8,0xd5b980)}
        rect(51,40,6,4,2,0xffbc64)
    }
}
