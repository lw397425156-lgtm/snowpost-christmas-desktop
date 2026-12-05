import SpriteKit

/// A small postal worker shares the loose balls and the finished snowman with the player.
final class SnowPostman: SKNode {
    let courier:SKSpriteNode
    func setSkin(_ skin:Skin) {
        let texture=skin.images[.idle]!
        courier.texture=texture
        courier.size=CGSize(width:49*texture.size().width/texture.size().height,height:49)
    }
    private let shot = sprite(WinterArt.orb, 9, 9)
    private var buildTime: CGFloat = 0
    private var builderStart: CGFloat = 0
    private var building: Int?
    private var playTime: CGFloat = 0
    private var friendOrigin: CGFloat?
    private var x: CGFloat?
    private var step: CGFloat = 0
    private var resumeAt: CGFloat = 3
    private var direction: CGFloat = 1

    init(skin:Skin) {
        courier=SKSpriteNode()
        super.init()
        setSkin(skin)
        courier.anchorPoint = pt(0.5,0)
        addChild(courier)
        addChild(shot)
        shot.isHidden = true
    }
    required init?(coder: NSCoder) { fatalError() }

    func pause(until time: CGFloat) {
        building = nil
        friendOrigin = nil
        playTime = 0
        resumeAt = time
        shot.isHidden = true
    }

    func update(_ yard: SnowPlay, time: CGFloat, dt: CGFloat) {
        let lane = yard.lane
        let home = lane.minX + lane.width * 0.18
        let floor = lane.maxY + 5
        let inset = min(20, lane.width / 2)
        func bounded(_ value: CGFloat) -> CGFloat {
            min(lane.maxX - inset, max(lane.minX + inset, value))
        }
        let oldX = bounded(x ?? home - 65)
        var nextX = oldX
        var hop: CGFloat = 0
        var lean: CGFloat = 0
        shot.isHidden = true

        if time >= resumeAt && yard.dragging == nil {
            if yard.stack.count == 3, let base = yard.anchor,
               abs(yard.support(base) - floor) < 3, lane.minX...lane.maxX ~= base.x {
                building = nil
                let origin = friendOrigin ?? base.x
                friendOrigin = origin
                playTime += dt
                // Walk together, stop to exchange a pair of snowballs, then set off again.
                let phase = playTime.truncatingRemainder(dividingBy: 8)
                let pace = ease(phase / 2) - ease((phase - 6) / 2)
                let friendX = bounded(origin + 26 * pace)
                yard.anchor = pt(friendX, floor)
                yard.friendHop = 1.9 * abs(sin(phase * 10)) * (arc(phase / 2) + arc((phase-6)/2))
                let side: CGFloat = origin - lane.minX > 78 ? -1 : 1
                let goal = bounded(friendX + side * 63)
                nextX += max(-42 * dt, min(42 * dt, goal - oldX))
                direction = friendX >= nextX ? 1 : -1
                let hand = pt(nextX + direction * 17, floor + 24)
                let target = pt(friendX - direction * 8, floor + 35)
                for (start, from, to) in [(CGFloat(2.4),hand,target),(CGFloat(4.0),target,hand)] {
                    let u = (phase - start) / 0.67
                    if (0...1).contains(u) {
                        shot.isHidden = false
                        shot.position = between(from,to,u)
                        shot.position.y += 32 * arc(u)
                    }
                }
                lean = 0.18 * arc((phase - 2.2) / 0.35)
                hop = 6 * arc((phase - 4.62) / 0.38)
                yard.friendHop += 5 * arc((phase - 3.02) / 0.38)
            } else if let i = yard.balls.indices.first(where: { !yard.stack.contains($0) }) {
                let ball = yard.balls[i]
                let base = yard.anchor ?? pt(home, floor)
                // Manually placed pieces on other surfaces stay where the player put them.
                let reachable = abs(ball.position.y - yard.radii[i] - floor) < 3
                    && abs(yard.support(base) - floor) < 3
                    && (lane.minX...lane.maxX).contains(ball.position.x)
                    && (lane.minX...lane.maxX).contains(base.x)
                if reachable {
                    if building != i {
                        building = i
                        buildTime = 0
                        builderStart = oldX
                    }
                    buildTime += dt
                    let loose = ball.position
                    let sign: CGFloat = base.x >= loose.x ? 1 : -1
                    let grip = loose.x - sign * (yard.radii[i] + 13)
                    let approach = max(0.42, abs(grip - builderStart) / 65)
                    let roll = ease((buildTime - approach) / 1.05)
                    let lift = ease((buildTime - approach - 1.05) / 0.62)
                    nextX = bounded(blend(builderStart,grip,ease(buildTime/approach)) + (base.x - loose.x) * roll)
                    if buildTime >= approach { direction = sign }
                    ball.position.x = blend(loose.x,base.x,roll)
                    ball.zRotation = -(ball.position.x - loose.x) / yard.radii[i]
                    let height = yard.stack.filter { yard.radii[$0] >= yard.radii[i] }.reduce(CGFloat.zero) { $0 + 2 * yard.radii[$1] - 2 }
                    ball.position.y += height * lift + 5 * arc(lift)
                    lean = 0.13 * sin(.pi * roll)
                    if lift >= 1 {
                        if yard.stack.isEmpty { yard.anchor = base }
                        yard.assemble(i, automatic: true)
                        building = nil
                    }
                } else {
                    building = nil
                }
            }
        }
        let distance = nextX - oldX
        if abs(distance) > 0.02 {
            step += abs(distance) * 0.24
            if building == nil || buildTime < 0.36 { direction = distance > 0 ? 1 : -1 }
        }
        x = nextX
        courier.xScale = direction
        courier.zRotation = direction * (lean + min(1,abs(distance)) * sin(step) * 0.08)
        courier.position = pt(nextX,floor + hop + min(1,abs(distance)) * abs(sin(step)) * 2.2)
    }
}
