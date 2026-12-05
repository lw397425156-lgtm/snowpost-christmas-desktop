import SpriteKit

struct ChristmasLetter {
    let sender:String
    let lines:[String]

    init(_ sender:String,_ first:String,_ second:String) {
        self.sender=sender;lines=[first,second]
    }
}

final class ChristmasPostcards {
    static let shared=ChristmasPostcards()
    static let letters=[
        ChristmasLetter("驯鹿领队","今晚的雪橇晚了三分钟。","领队在每个红灯前都停下来比鼻子。"),
        ChristmasLetter("奶龙圣诞老人","你留的姜饼我只尝了一口。","如果盘子空了，那一口可能有点大。"),
        ChristmasLetter("雪人邮差","这封信原本贴了一枚雪花邮票。","现在左上角那点湿的，就是它。"),
        ChristmasLetter("企鹅值班员","平安夜的路太滑，我摔了一跤。","后面的企鹅排好队，以为这里是滑梯。"),
        ChristmasLetter("北极打包室","你那份礼物特别好认。","蝴蝶结打了八次，现在谁也解不开。"),
        ChristmasLetter("圣诞袜招领处","今早收到一双会打呼噜的圣诞袜。","翻开一看，里面各睡着一只猫。"),
        ChristmasLetter("雪橇维修班","我们给雪橇装上了静音铃铛。","摇了一晚上，也没听出修好了没有。"),
        ChristmasLetter("糖杖拐角邮局","圣诞树顶的星星今天请假。","它说难得放晴，想上天看看同事。"),
        ChristmasLetter("围巾猫","请替我告诉圣诞老人，礼物很合心意。","尤其是那个刚好能把我装进去的纸箱。"),
        ChristmasLetter("奶龙小精灵","今年的平安夜值班表终于排好了。","我负责试吃。剩下的事，明年再排。"),
        ChristmasLetter("雪地邮局","送你一张圣诞雪仗停战券。","举高一点，我这颗雪球已经扔出去了！"),
        ChristmasLetter("邮局小狗","我循着饼干香找到了你家。","门牌号没记住，下次请继续烤。"),
        ChristmasLetter("驯鹿领航员","地图上画着一个好大的烟囱。","飞近才发现，是你桌上的热可可。"),
        ChristmasLetter("礼物仓库","包裹里有一份会响的惊喜。","麻烦轻拆，铃铛刚把自己哄睡着。"),
        ChristmasLetter("雪人邮差","你的圣诞愿望写得太长。","我们把它卷成了围巾，正围着送过来。"),
        ChristmasLetter("北极厨房","你订的雪花形饼干已出炉。","每片都不一样，主要是模具压歪了。"),
        ChristmasLetter("北极厨房","平安夜的汤还在小火上。","愿你回家时，有人听见钥匙响就去拿碗。"),
        ChristmasLetter("雪地邮局","信封里装了半天假，收件人是你。","愿你睡个好觉，醒来还有热早餐。"),
        ChristmasLetter("守夜的小精灵","今晚替你看了一会儿星星。","许的愿很小：愿你惦记的人都平安。"),
        ChristmasLetter("驯鹿领队","今年最后一班雪橇给你留了座。","愿奔忙了一年的你，也有人顺路送回家。"),
        ChristmasLetter("雪人邮差","热可可附赠一圈奶胡子。","愿你今天照镜子时，忍不住笑出声。"),
        ChristmasLetter("松果面包房","刚出炉的第一块面包，给你。","愿平常的早晨也有值得期待的一口。"),
        ChristmasLetter("围巾猫","你织的围巾有一针歪了。","我最喜欢那里，一摸就知道是你织的。"),
        ChristmasLetter("北极收发室","有封家书只写了五个字。","「你几点到家？」我读了两遍，都觉得暖。"),
        ChristmasLetter("圣诞树下的小狗","你还没到家，我就开始摇尾巴了。","钥匙响起以前，我也一直爱你。"),
        ChristmasLetter("驯鹿领航员","绕了两条街才找到这扇窗。","有人托我捎句话：想你了，冬天多添衣。"),
        ChristmasLetter("奶龙圣诞老人","今天也把你的名字写进了礼物册。","就算这一年什么奖都没拿，也有你一份。"),
        ChristmasLetter("企鹅值班员","我把最后一块姜饼掰成了两半。","一半给想念的人，一半留给自己。"),
        ChristmasLetter("温室小精灵","窗台那盆土安静了整整一个冬天。","今早浇水，碰见一小点绿。写信告诉你。"),
        ChristmasLetter("修灯的奶龙","昨天坏掉的那串灯，今天亮了一颗。","今晚就借这一颗，陪你读完这封信。"),
        ChristmasLetter("雪橇学徒","第一天学飞，我只越过了一道篱笆。","可从那边看回来，我已经在新地方啦。"),
        ChristmasLetter("北极图书室","给你寄了一枚新书签。","明年翻到哪一页都好，故事还长。"),
        ChristmasLetter("雪人邮差","大雪把昨天的脚印全盖住了。","今天想换条路走？我陪你踩第一串脚印。"),
        ChristmasLetter("糖杖拐角邮局","去年没寄出的愿望，今年也收。","邮筒还在老地方，红屋顶下，等你。")
    ]
    private var remaining=[Int]()
    private var last:Int?
    func draw()->ChristmasLetter {
        if remaining.isEmpty {
            remaining=Array(Self.letters.indices).shuffled()
            if remaining.last==last {remaining.swapAt(0,remaining.count-1)}
        }
        let index=remaining.removeLast()
        last=index
        return Self.letters[index]
    }
}

final class LetterCard:SKNode {
    static let size=CGSize(width:628,height:224)
    var pageBounds:CGRect {
        let w=Self.size.width*xScale,h=Self.size.height*yScale
        return CGRect(x:position.x-w/2,y:position.y-h/2,width:w,height:h)
    }
    func place(near point:CGPoint,in bounds:CGRect) {
        let scale=min(2.0/3.0,bounds.width/Self.size.width,bounds.height/Self.size.height)
        setScale(scale)
        let hw=Self.size.width*scale/2,hh=Self.size.height*scale/2
        position=pt(min(max(point.x,bounds.minX+hw),bounds.maxX-hw),
                    min(max(point.y,bounds.minY+hh),bounds.maxY-hh))
    }
    private let body=(0..<2).map{_ in SKLabelNode(fontNamed:"PingFangSC-Medium")}
    private let signature=SKLabelNode(fontNamed:"PingFangSC-Semibold")
    override init() {
        super.init()
        let paper=SKShapeNode(rectOf:Self.size,cornerRadius:20)
        paper.lineWidth=2;paper.fillColor=tint(0xfff0ce);paper.strokeColor=tint(0xa77b48)
        addChild(paper)
        let title=SKLabelNode(fontNamed:"PingFangSC-Semibold")
        title.text="雪地邮局 · 圣诞来信";title.fontSize=22;title.fontColor=tint(0x23624f)
        title.horizontalAlignmentMode = .left;title.position=pt(-276,66);addChild(title)
        let stamp=SKLabelNode(fontNamed:"AppleColorEmoji");stamp.text="🎄";stamp.fontSize=34
        stamp.position=pt(264,54);addChild(stamp)
        for (i,label) in body.enumerated() {
            label.fontSize=28;label.fontColor=tint(0x533e31);label.horizontalAlignmentMode = .left
            label.position=pt(-276,16-CGFloat(i)*42);addChild(label)
        }
        signature.fontSize=22;signature.fontColor=tint(0x9e3034)
        signature.horizontalAlignmentMode = .right;signature.position=pt(274,-76);addChild(signature)
    }
    required init?(coder:NSCoder){fatalError()}
    func write(_ letter:ChristmasLetter) {
        for (label,line) in zip(body,letter.lines) {
            label.setScale(1);label.text=line
            if label.frame.width>552 {label.setScale(552/label.frame.width)}
        }
        signature.text="—— "+letter.sender
    }
}
