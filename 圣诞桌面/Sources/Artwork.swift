import AppKit
import SpriteKit

func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x:x,y:y) }
func clamp(_ x: CGFloat) -> CGFloat { min(1,max(0,x)) }
func ease(_ x: CGFloat) -> CGFloat { let t=clamp(x); return t*t*(3-2*t) }
func blend(_ a: CGFloat,_ b: CGFloat,_ t: CGFloat)->CGFloat { a+(b-a)*t }
func arc(_ t:CGFloat)->CGFloat { let x=clamp(t); return 4*x*(1-x) }
func between(_ a:CGPoint,_ b:CGPoint,_ t:CGFloat)->CGPoint { pt(blend(a.x,b.x,t),blend(a.y,b.y,t)) }
func tint(_ hex:Int, _ alpha:CGFloat=1)->NSColor {
    NSColor(srgbRed:CGFloat(hex>>16 & 255)/255,green:CGFloat(hex>>8 & 255)/255,blue:CGFloat(hex & 255)/255,alpha:alpha)
}
func picture(_ w:CGFloat,_ h:CGFloat,_ body:()->Void)->SKTexture {
    let im=NSImage(size:NSSize(width:w*2,height:h*2)); im.lockFocus()
    let t=NSAffineTransform();t.scale(by:2);t.concat();body();im.unlockFocus()
    let tex=SKTexture(image:im);tex.filteringMode = .linear;return tex
}
func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ rad:CGFloat,_ color:Int) {
    tint(color).setFill();NSBezierPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),xRadius:rad,yRadius:rad).fill()
}
func oval(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:Int) {
    tint(color).setFill();NSBezierPath(ovalIn:CGRect(x:x,y:y,width:w,height:h)).fill()
}
func poly(_ points:[CGPoint],_ color:Int,stroke:CGFloat=0) {
    let path=NSBezierPath();path.move(to:points[0]);for p in points.dropFirst(){path.line(to:p)}
    if stroke>0 {path.lineJoinStyle = .round;path.lineCapStyle = .round;path.lineWidth=stroke;tint(color).setStroke();path.stroke()}
    else {path.close();tint(color).setFill();path.fill()}
}
func glyph(_ s:String,_ size:CGFloat,_ x:CGFloat,_ y:CGFloat,_ color:Int){
    (s as NSString).draw(at:pt(x,y),withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:.semibold),.foregroundColor:tint(color)])
}
func sprite(_ t:SKTexture,_ w:CGFloat,_ h:CGFloat)->SKSpriteNode {
    let n=SKSpriteNode(texture:t,size:CGSize(width:w,height:h));return n
}
enum Costume:String, CaseIterable { case post,elf,child,santa }
final class Art {
    static let shared=Art()
    // The body art, frame and driver mask share this side-window aperture.
    static let sideWindow=[pt(80,37),pt(80,64),pt(84,68),pt(104,68),pt(122,43),pt(122,38)]
    static let trucks=MailShell.all.map(makeTruck)
    let truck=Art.trucks[0]
    static func makeTruck(_ shell:MailShell)->SKTexture { picture(142,79){
        rect(6,10,126,13,5,0x233e43)
        rect(7,18,77,54,8,shell.dark);rect(10,24,69,45,6,shell.body)
        rect(11,59,66,9,4,shell.light);rect(13,30,61,3,1,0xf8bd32)
        poly([pt(79,14),pt(77,64),pt(83,72),pt(107,72),pt(127,42),pt(131,37),pt(137,24),pt(136,14)],shell.dark)
        poly(sideWindow,0x29474b)
        rect(84,17,33,19,3,shell.body);rect(87,31,6,2,1,0xd7c897)
        rect(129,26,8,6,2,0xffdf89);rect(2,22,6,6,1,0xdf7460);rect(2,12,138,5,2,0xe8a52c)
        // A cream enamel postmark stays legible against every body color.
        poly([pt(56,38),pt(58,44),pt(61,43),pt(65,48),pt(65,42),pt(62,39)],0x00572e)
        poly([pt(56,38),pt(51,44),pt(55,44),pt(55,48),pt(60,44)],0x00b458)
        for (x,y) in [(55,37),(59,37),(57,40)] {oval(CGFloat(x),CGFloat(y),4.2,4.2,0xff2443)}
        oval(19,29.5,34,34,0xe9b750)
        oval(20.5,31,31,31,0xfff0c9)
        glyph("邮",24,24,30.8,0x124634)
        for x in [20,112]{oval(CGFloat(x)-9,3,22,21,0x294648)}
    } }
    let wheel=picture(22,22){
        oval(0,0,22,22,0x25373a);oval(3,3,16,16,0x4a6260);oval(6,6,10,10,0xdbbc83)
        poly([pt(11,6),pt(11,16)],0x917848,stroke:1.8);oval(9,9,4,4,0xf9e7b4)
    }
    let letter=picture(43,31){
        rect(1,1,41,28,3,0xbe9563);rect(1,3,41,27,3,0xffebc2)
        poly([pt(2,28),pt(21,14),pt(41,28)],0xb08056,stroke:1.25)
        oval(18,12,7,7,0xb75241);rect(33,22,6,5,0.5,0x679c88)
    }
    let sled=picture(116,40){
        poly([pt(8,28),pt(27,22),pt(79,21),pt(104,36),pt(100,20),pt(88,12),pt(18,12)],0xe01437)
        poly([pt(8,28),pt(25,25),pt(77,24),pt(105,36)],0xffcb34,stroke:3)
        for x in [27,76]{poly([pt(CGFloat(x),13),pt(CGFloat(x)+6,6)],0xbf7510,stroke:3)}
        poly([pt(5,5),pt(87,5),pt(101,8),pt(112,16)],0xf7b222,stroke:4)
    }
    let deer=picture(71,60){
        oval(10,12,40,19,0xb87946);oval(29,16,23,18,0xc88a51)
        poly([pt(38,25),pt(49,44),pt(58,39),pt(51,20)],0xbe8050)
        oval(45,33,18,14,0xc78c57);oval(58,33,11,8,0xd7a46d);oval(65,36,5,5,0xf21930)
        oval(55,41,2.8,3,0x302b26);poly([pt(47,43),pt(39,48),pt(45,39)],0xb67847)
        for x in [49,55]{let a=CGFloat(x);poly([pt(a,45),pt(a-2,51),pt(a-1,58)],0xe5be7b,stroke:2.4);poly([pt(a-2,52),pt(a-7,56)],0xe5be7b,stroke:2)}
        poly([pt(11,23),pt(4,28),pt(7,19)],0xeee0b5);poly([pt(45,28),pt(54,24)],0xc41032,stroke:4);oval(47,20,4,4,0xf0bf63)
    }
    let leg=picture(20,23){poly([pt(10,21),pt(9,11),pt(3,3)],0xaf7447,stroke:3.5);poly([pt(3,3),pt(1,2)],0x523c30,stroke:3.5)}
    let gift=picture(25,27){rect(2,2,21,18,3,0xd90e3a);rect(1,17,23,4,1,0xff3549);rect(10,2,4,19,1,0xffce2c);oval(4,20,8,5,0xffce2c);oval(12,20,8,5,0xffce2c)}
    let snow=picture(12,12){oval(0,0,12,12,0xd4e7ef);oval(1.5,2.5,9,9,0xfbfbf5)}
    let satchel=picture(24,22){rect(2,3,20,14,4,0x946644);rect(1,11,22,8,2,0xbf925a);rect(11,9,3,5,1,0xe7c17f)}
    let tuft=picture(20,20){oval(1,1,18,18,0xfff4d8);oval(4,5,12,12,0xfff9e9)}
    let coil=picture(29,35){
        for i in 0..<3 {let p=NSBezierPath(ovalIn:CGRect(x:3+i*2,y:4+i,width:18,height:24));tint(0xccac70).setStroke();p.lineWidth=1.8;p.stroke()}
    }
    let hats:[Costume:SKTexture]=Dictionary(uniqueKeysWithValues:Costume.allCases.map{role in
        (role,picture(55,31){
            switch role {
            case .post:
                oval(5,10,41,16,0x006345);oval(7,14,36,12,0x059256)
                rect(5,8,44,6,3,0x243e4b);poly([pt(27,10),pt(52,8),pt(45,5),pt(25,6)],0x263f49)
                oval(31,12,5,5,0xffc52f)
            case .santa,.elf,.child:
                let c=role == .elf ? 0x03964b : role == .child ? 0xe3334c : 0xce1030
                poly([pt(4,7),pt(12,20),pt(27,29),pt(42,22),pt(51,12),pt(34,17),pt(37,7)],c)
                rect(3,4,37,7,3,0xf4ead0);oval(47,9,7,7,0xffedce)
            }
        })
    })
}

extension Art {
    static let fronts=MailShell.all.map(front)
    static let cabFront=fronts[0]
    static func front(_ shell:MailShell)->SKTexture { picture(142,81){
        // Thin pillars leave the sitter's hands and wheel visible through the side window.
        poly([pt(77,24),pt(77,65),pt(81,70),pt(107,70),pt(126,43)],shell.dark,stroke:3.7)
        poly([pt(77,69),pt(82,72),pt(106,72)],shell.light,stroke:3.7)
        poly([pt(107,68),pt(119,48),pt(124,44)],0xb3d6cd,stroke:1.5)
        poly([pt(79,38),pt(121,38),pt(124,42)],shell.light,stroke:2)
        poly([pt(114,54),pt(119,47)],0xcce2d9,stroke:1.0)
        poly([pt(116,39),pt(131,37),pt(137,26),pt(136,18),pt(116,18)],shell.body)
        rect(129,27,8,5,2,0xffdf9d)
    } }
    static let seat=picture(35,28){
        poly([pt(3,25),pt(5,6),pt(26,5),pt(32,8)],0x344b48,stroke:5.5)
        poly([pt(4,24),pt(7,9),pt(27,8)],0xa17f59,stroke:3.5)
    }
}


struct MailShell {
    let name:String,body:Int,dark:Int,light:Int
    static let all=[
        MailShell(name:"冬青绿",body:0x007b48,dark:0x005235,light:0x16ab64),
        MailShell(name:"莓果红",body:0xc91f43,dark:0x841335,light:0xf94e67),
        MailShell(name:"星夜蓝",body:0x285baf,dark:0x1d3770,light:0x538deb),
        MailShell(name:"蜂蜜橙",body:0xdb840e,dark:0x95501a,light:0xffbb42)]
}
