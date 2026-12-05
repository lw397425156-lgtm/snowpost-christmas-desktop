import SpriteKit

enum BuddyKind:Int,CaseIterable {
    case deer,dragon,penguin,cat,dog
    var outfit:DragonOutfit? {
        switch self {
        case .deer: return .deer
        case .penguin: return .penguin
        case .cat: return .cat
        case .dog: return .dog
        case .dragon: return nil
        }
    }
    var height:CGFloat {
        switch self {
        case .deer: return 49
        case .penguin,.cat,.dog: return 43
        case .dragon: return 34
        }
    }
    var name:String {["驯鹿","奶龙小精灵","企鹅","围巾猫","邮局小狗"][rawValue]}
}

final class Companion:SKNode {
    let kind:BuddyKind
    let figure:SKNode
    private var greeted:CGFloat = -10
    init(kind:BuddyKind,skin:Skin?){
        self.kind=kind
        if kind == .deer {
            let deer=Reindeer()
            deer.setSkin(skin);deer.setScale(0.7);deer.position.y=19
            figure=deer
        } else {
            figure=Puppet(.elf,height:kind.height,skin:skin!)
        }
        super.init();addChild(figure)
    }
    required init?(coder:NSCoder){fatalError()}
    func setSkin(_ skin:Skin?) {
        if let deer=figure as? Reindeer {deer.setSkin(skin)}
        else if let actor=figure as? Puppet,let skin {actor.skin=skin}
    }
    func greet(_ t:CGFloat){greeted=t}
    func walk(_ t:CGFloat,_ dt:CGFloat,spot:Int,width:CGFloat,floor:(CGFloat)->CGFloat) {
        let phase=t*0.28+CGFloat(spot)*2.4
        let center=0.10+0.80*(CGFloat(spot)*0.382).truncatingRemainder(dividingBy:1)
        let x=max(20,min(width-20,width*center+35*sin(phase)))
        let gait=t*5+CGFloat(spot), hop=arc((t-greeted)/0.65)
        position=pt(x,floor(x)+abs(sin(gait))*1.8+hop*19)
        xScale=cos(phase)>=0 ? 1:-1
        if let deer=figure as? Reindeer {deer.stride(gait,t,dt)}
        (figure as? Puppet)?.act(Acting(pose:kind == .dragon && sin(gait)>0 ? .stride:.idle,
                          step:gait,walk:0.6,reach:hop),t,dt)
        figure.zRotation=0.055*sin(gait)+hop*0.12
    }
}
