import AppKit
import SpriteKit

enum GarlandCharms {
    // Place a pendant between two bulbs. The first gap always holds a stocking.
    static func kind(inGap gap:Int)->Int? {
        gap.isMultiple(of:3) ? (gap/3)%6:nil
    }
    static func frame(at pin:CGPoint,diameter:CGFloat,spacing:CGFloat)->CGRect {
        let h=min(spacing*0.94, max(19,diameter*1.65))
        return CGRect(x:pin.x-h*0.38,y:pin.y-h,width:h*0.76,height:h)
    }
    static let images:[NSImage]=(0..<6).map { kind in
        NSImage(size:CGSize(width:38,height:50),flipped:false){ _ in
            func path(_ points:[CGPoint],_ color:Int,_ width:CGFloat) {
                let p=NSBezierPath();p.move(to:points[0])
                for point in points.dropFirst(){p.line(to:point)}
                p.lineWidth=width;p.lineCapStyle = .round;p.lineJoinStyle = .round
                tint(color).setStroke();p.stroke()
            }
            let loop=NSBezierPath(ovalIn:CGRect(x:16,y:35,width:6,height:14))
            tint(0xf4c86a).setStroke();loop.lineWidth=1.8;loop.stroke()
            if kind==0 {
                let sock=NSBezierPath();sock.move(to:pt(10,37));sock.line(to:pt(27,37))
                sock.line(to:pt(27,17))
                sock.curve(to:pt(21,7),controlPoint1:pt(28,11),controlPoint2:pt(24,9))
                sock.line(to:pt(12,3))
                sock.curve(to:pt(4,13),controlPoint1:pt(3,0),controlPoint2:pt(-1,8))
                sock.line(to:pt(11,18));sock.close()
                NSGradient(colors:[tint(0xfe3346),tint(0xb0092b)])?.draw(in:sock,angle:15)
                rect(8,32,21,8,3,0xfff2d5)
                for x in [12,18,24] {path([pt(CGFloat(x),34),pt(CGFloat(x)+1,38)],0xdccbae,1)}
                path([pt(12,23),pt(16,20),pt(20,23),pt(24,20)],0xffeab6,1.6)
            } else if kind==1 {
                oval(15,4,8,8,0xe68722)
                let bell=NSBezierPath();bell.move(to:pt(4,12))
                bell.curve(to:pt(11,30),controlPoint1:pt(10,18),controlPoint2:pt(8,26))
                bell.curve(to:pt(27,30),controlPoint1:pt(14,40),controlPoint2:pt(24,40))
                bell.curve(to:pt(34,12),controlPoint1:pt(30,25),controlPoint2:pt(28,19));bell.close()
                NSGradient(colors:[tint(0xbf6816),tint(0xffed98),tint(0xffbd2c),tint(0xbf6816)])?.draw(in:bell,angle:0)
                rect(3,9,32,5,2,0xffcd50)
                poly([pt(18,35),pt(8,39),pt(9,31)],0xcc1733)
                poly([pt(19,35),pt(28,39),pt(29,32)],0xd91d37)
                oval(16,32,6,6,0xff4052)
            } else if kind==2 {
                let cane=NSBezierPath();cane.move(to:pt(14,5));cane.line(to:pt(20,30))
                cane.curve(to:pt(8,31),controlPoint1:pt(23,43),controlPoint2:pt(7,43))
                cane.lineCapStyle = .round;cane.lineWidth=7;tint(0xffefd8).setStroke();cane.stroke()
                cane.setLineDash([5,6],count:2,phase:1);cane.lineCapStyle = .butt
                tint(0xe71939).setStroke();cane.stroke()
                poly([pt(18,22),pt(11,26),pt(11,19)],0x087745)
                poly([pt(18,22),pt(26,25),pt(24,18)],0x07804c)
                oval(16,20,4,4,0xf4ba40)
            } else if kind==3 {
                let wreath=NSBezierPath(ovalIn:CGRect(x:5,y:7,width:28,height:28))
                wreath.lineWidth=7;tint(0x297646).setStroke();wreath.stroke()
                for (x,y) in [(6,18),(11,9),(24,9),(27,24)] {oval(CGFloat(x),CGFloat(y),5,5,0xff3447)}
                poly([pt(18,32),pt(9,39),pt(9,29)],0xe82a40);poly([pt(18,32),pt(29,39),pt(29,29)],0xc02539)
            } else if kind==4 {
                oval(8,14,22,22,0xda914c);oval(10,27,18,17,0xd5924c)
                path([pt(5,28),pt(18,23),pt(32,28)],0xd5924c,7)
                path([pt(15,17),pt(11,6)],0xc78448,8);path([pt(22,17),pt(27,6)],0xc78448,8)
                oval(14,35,2.5,3,0x61402c);oval(21,35,2.5,3,0x61402c)
                path([pt(16,32),pt(19,30.5),pt(22,32)],0xffefcb,1.4)
                oval(17,20,4,4,0xd52f3d);oval(17,14,4,4,0xfff1d3)
            } else {
                rect(16,32,6,7,1,0xe9b248);oval(5,6,28,29,0xce2843)
                path([pt(9,25),pt(14,23),pt(20,26),pt(26,23),pt(30,25)],0xffe8b3,2.1)
                for x in [11,18,25]{oval(CGFloat(x),16,3,3,0xffeac5)}
            }
            return true
        }
    }
    static let textures=images.map{SKTexture(image:$0)}
}
