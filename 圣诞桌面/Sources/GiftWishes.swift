import SpriteKit

final class GiftWishes {
    static let shared = GiftWishes()

    private static let life = [
        "愿你忙着赶路的时候，\n也赶得上一场好看的日落。",
        "绕了点路也好，\n说不定那条街的面包刚出炉。",
        "愿你到了岔路口，\n还有挑一条喜欢的路的自由。",
        "有些答案，要等走过这一段，\n回头才看得清。",
        "愿日历上总有一个日子，\n让你光是想想就有点期待。",
        "今天过得寻常也很好。\n热汤冒着气，窗边有点光。",
        "愿你攒下的勇气，\n刚好够推开那扇想进的门。",
        "下次遇见喜欢的风景，\n祝你有时间坐一会儿。",
        "许个小愿望吧。\n今年还有空白，故事还能往下写。",
        "要是明天的事太多，\n今晚先只管把被子盖好。",
        "祝你偶尔也有这样的下午，\n没有安排，却过得很有意思。",
        "愿你多年后说起今天，\n还记得一件让你笑出声的小事。"
    ]
    private static let love = [
        "愿有人记得你随口说的喜欢，\n下次见面，悄悄带来。",
        "愿你说起一件小事，\n也有人放下手机，听你讲完。",
        "给好久没见的朋友留个位子，\n下次见面，接着上次聊。",
        "喜欢谁做的菜，就夸一句吧。\n做饭的人能高兴好久。",
        "愿你的手机偶尔亮起来，\n有人说，刚路过你的老地方。",
        "愿你身边有这样一个人，\n两个人安静地坐着，也很自在。",
        "想到谁，就把祝福送给谁。\n一句「最近好吗」就够开头。",
        "愿有人和你分最后一块蛋糕，\n把有草莓的那半边推给你。",
        "愿你有个能说真话的人，\n连「我今天有点难过」都好开口。",
        "愿有人记得你喝茶的习惯，\n也愿意陪你慢慢喝完这杯。",
        "送你两枚小小的平安符，\n一枚给你，一枚给你惦记的人。",
        "愿每次告别的时候，\n你们都还有下次想一起做的事。"
    ]
    private static let selfKindness = [
        "给那个总说「我都行」的你，\n一次先挑自己最喜欢的机会。",
        "今天把最圆的那颗草莓，\n留给自己。",
        "你也在自己要照顾的人里面。\n来，趁热喝一口。",
        "今天哪怕只做完一件小事，\n也可以心安理得地收工。",
        "小时候舍不得用的漂亮贴纸，\n今天就给自己贴一颗。",
        "累了就歇一会儿。\n这份礼物，躺着也能收。",
        "愿你照镜子的时候，\n也用看好朋友的那种眼光。",
        "如果今天打了个退堂鼓，\n明天也可以重新报名。",
        "送你一段谁也不催的时间，\n拿来发呆，正合适。",
        "想学的那首歌，今天哼两句。\n走调也算开了个好头。",
        "把自己的生日圈起来吧，\n你也值得被提前期待。",
        "今晚给自己写句评语吧，\n「辛苦了，我知道。」"
    ]
    private static let christmas = [
        "要是你那里没下雪，\n桌面上这一场，专门送给你。",
        "平安夜最想收到的回信，\n大概就是一句「我到家啦」。",
        "奶龙在袋底留了颗星星。\n喏，最亮的这颗给你。",
        "借你一盏圣诞树上的小灯，\n晚归的时候，给你照最后几步路。",
        "驯鹿今天多跑了一站，\n来把这句圣诞快乐当面送给你。",
        "今晚的热可可归你，\n杯底那颗还没化的棉花糖也归你。",
        "愿你拆开圣诞礼物时，\n还会像小时候一样摇一摇、猜一猜。",
        "平安夜许的愿，可以小一点。\n比如明早醒来，刚好睡饱。",
        "今年的圣诞袜挂低一点吧，\n好让腿短的奶龙也能给你塞满。",
        "雪地邮局盖了个铃铛章。\n这封信一拆，圣诞就到了。",
        "圣诞树顶的星星托我问你，\n今晚愿不愿意一起闪一下？",
        "愿你明年翻出这串圣诞灯时，\n还记得今年让你开心的那件事。"
    ]
    static let themes = [life, love, selfKindness, christmas]
    private var remaining = [String]()
    private var last: String?

    func draw() -> String {
        if remaining.isEmpty {
            var themes = Self.themes.map { $0.shuffled() }
            var round = [String]()
            while themes.contains(where: { !$0.isEmpty }) {
                for index in themes.indices.shuffled() {
                    if let wish = themes[index].popLast() { round.append(wish) }
                }
            }
            if round.first == last { round.swapAt(0, 1) }
            remaining = round.reversed()
        }
        let wish = remaining.removeLast()
        last = wish
        return wish
    }
}

final class GiftWishCard: SKShapeNode {
    init(wish: String, availableWidth: CGFloat) {
        super.init()
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 2
        let label = SKLabelNode()
        label.numberOfLines = 0
        label.preferredMaxLayoutWidth = max(1, min(270, availableWidth - 34))
        label.attributedText = NSAttributedString(string: wish, attributes: [
            .font: NSFont(name: "PingFangSC-Medium", size: 14) ?? NSFont.systemFont(ofSize: 14),
            .foregroundColor: tint(0xfff2d1),
            .paragraphStyle: paragraph
        ])
        let ink = label.frame
        label.position = pt(-ink.midX, -ink.midY)
        addChild(label)
        let width = ceil(ink.width) + 28, height = ceil(ink.height) + 16
        let rect = CGRect(x: -width/2, y: -height/2, width: width, height: height)
        path = CGPath(roundedRect: rect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        fillColor = tint(0x104738)
        strokeColor = tint(0xf3cd80)
        lineWidth = 1
        zPosition = 14
    }
    required init?(coder: NSCoder) { fatalError() }

    func show(near gift: CGPoint, inside bounds: CGRect, on parent: SKNode) {
        let others = parent.children.compactMap { $0 as? GiftWishCard }
        let w = frame.width/2, h = frame.height/2, gap:CGFloat = 6
        let x = min(max(bounds.minX + w, gift.x), bounds.maxX - w)
        let above = gift.y + h + 14, below = gift.y - h - 14
        func fit(_ y: CGFloat) -> CGFloat { min(max(bounds.minY+h, y), bounds.maxY-h) }
        var candidates = [fit(above+h <= bounds.maxY ? above : below), fit(below)]
        let edges = others.flatMap { [$0.frame.maxY + gap + h, $0.frame.minY - gap - h] }
        candidates += edges.map(fit).sorted { abs($0-above) < abs($1-above) }
        func occupied(_ y: CGFloat) -> [GiftWishCard] {
            let box = CGRect(x: x-w, y: y-h, width: 2*w, height: 2*h).insetBy(dx: -2, dy: -2)
            return others.filter { $0.frame.intersects(box) }
        }
        let y = candidates.first(where: { occupied($0).isEmpty }) ?? candidates[0]
        for old in occupied(y) { old.removeFromParent() }
        position = pt(x, y)
        parent.addChild(self)
        run(.sequence([.wait(forDuration: 5.5), .fadeOut(withDuration: 0.35), .removeFromParent()]))
    }
}
