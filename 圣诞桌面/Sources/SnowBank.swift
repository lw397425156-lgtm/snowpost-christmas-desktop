import SpriteKit

// Each sample remembers when a wheel crossed it; fresh powder builds back slowly.
final class SnowBank:SKNode {
    let crust=SKShapeNode(),shade=SKShapeNode()
    var lastEdge=CGRect.zero,lastPaint:CGFloat = -1,lastWheel:CGFloat?
    var tracks=[CGFloat](repeating:-100,count:160)
    private var bladePass=[CGFloat](repeating:-100,count:160)
    override init(){
        super.init();addChild(shade);addChild(crust)
        shade.fillColor=tint(0xc0d8e6);shade.strokeColor=tint(0x9fbcc8,0.86);shade.lineWidth=0.65
        crust.fillColor=tint(0xfffdf6);crust.strokeColor=tint(0xe2edf0);crust.lineWidth=0.65
    }
    required init?(coder:NSCoder){fatalError()}
    private func depth(at i:Int,time t:CGFloat)->CGFloat {
        let u=CGFloat(i)/CGFloat(tracks.count-1)
        let shape=0.55+0.45*abs(sin(u*17.1+0.9)*cos(u*49.3))+0.23*sin(u*81)
        let taper=0.22+0.78*ease(min(u,1-u)*40)
        let fresh=HolidaySettings.shared.depth*(5.2+(6.7*shape+1.4*sin(u*139))*(0.54+0.46*ease(t/5)))
        return blend(3,fresh,ease((t-tracks[i])/31))*taper*ease((t-bladePass[i])/36)
    }
    // The blade only collects samples it has crossed, including thin wheel tracks.
    func scrape(from right:CGFloat,to left:CGFloat,time:CGFloat)->CGFloat {
        guard !isHidden,lastEdge.width>0,left<right else{return 0}
        let pitch=lastEdge.width/CGFloat(tracks.count-1)
        var area:CGFloat=0
        for i in tracks.indices {
            let x=lastEdge.minX+CGFloat(i)*pitch
            if x>=left && x<right {area+=depth(at:i,time:time)*pitch;bladePass[i] = .infinity}
        }
        return area
    }
    func finishPlowing(at time:CGFloat) {
        for i in bladePass.indices where bladePass[i].isInfinite {bladePass[i]=time}
    }
    func sweep(from start:CGFloat,to end:CGFloat,radius:CGFloat){
        guard lastEdge.width>0 else{return}
        let lo=min(start,end)-radius,hi=max(start,end)+radius
        for i in tracks.indices {
            let x=lastEdge.minX+lastEdge.width*CGFloat(i)/CGFloat(tracks.count-1)
            if x>=lo && x<=hi {tracks[i]=lastPaint}
        }
    }
    func paint(edge:CGRect?,t:CGFloat,wheel:CGFloat?,fade:CGFloat){
        guard let edge=edge else{isHidden=true;lastWheel=nil;return};isHidden=false
        if edge != lastEdge{lastEdge=edge;lastWheel=nil}
        if let wheel=wheel {
            if let prev=lastWheel,abs(wheel-prev)>0.08 && abs(wheel-prev)<edge.width*0.35 {
                for ax in [-45.0,45.0]{
                    let lo=min(prev,wheel)+ax-6,hi=max(prev,wheel)+ax+6
                    for i in tracks.indices{let x=edge.minX+edge.width*CGFloat(i)/CGFloat(tracks.count-1);if x>=lo && x<=hi{tracks[i]=t}}
                }
            };lastWheel=wheel
        }
        self.alpha=fade
        guard t-lastPaint>1/18 || lastPaint<0 else{return};lastPaint=t
        let bank=CGMutablePath(),ice=CGMutablePath()
        let base=edge.maxY-0.8
        // Close each snowy section separately so the ice rim clears with the snow.
        var first:Int?
        let pitch=edge.width/CGFloat(tracks.count-1)
        for i in tracks.indices {
            let height=depth(at:i,time:t)*fade
            let x=edge.minX+CGFloat(i)*pitch
            if height>0.12 {
                if first==nil {first=i;bank.move(to:pt(x,base));ice.move(to:pt(x,base))}
                let top=pt(x,base+height)
                bank.addLine(to:top);ice.addLine(to:top)
            }
            if let start=first,height<=0.12 || i==tracks.count-1 {
                let end=height>0.12 ? i:i-1
                bank.addLine(to:pt(edge.minX+CGFloat(end)*pitch,base));bank.closeSubpath()
                for k in (start...end).reversed() {
                    let u=CGFloat(k)/CGFloat(tracks.count-1)
                    let rim=min(depth(at:k,time:t),1.4+1.5*pow(abs(sin(u*26)),4))*fade
                    ice.addLine(to:pt(edge.minX+CGFloat(k)*pitch,base-rim))
                }
                ice.closeSubpath();first=nil
            }
        }
        shade.path=ice;crust.path=bank
    }
}
