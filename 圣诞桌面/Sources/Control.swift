import AppKit
import UniformTypeIdentifiers

final class Control: NSObject {
    let window: NSWindow, primary: NSButton, detail: NSTextField, swap: NSButton
    let theme=NSPopUpButton(),track=NSPopUpButton(),musicButton=NSButton(),music=MusicBox()
    private let cfg=HolidaySettings.shared, skins:NSMenu
    private weak var owner:SnowApp?
    private var actions=[NSControl:()->Void](),live=[NSControl]()
    private var launchCommands=[NSControl]()
    let sample=GarlandSample()
    private var timer: Timer?
    private let green=tint(0x087644), ink=tint(0x24443c)
    private let columnWidth:CGFloat=332

    init(owner:SnowApp,skins:NSMenu){
        self.owner=owner;self.skins=skins
        let height = min(838,(NSScreen.main?.visibleFrame.height ?? 800)-60)
        window=NSWindow(contentRect:CGRect(x:0,y:0,width:710,height:height),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title="奶龙圣诞桌面 · 雪地邮局"
        window.appearance=NSAppearance(named:.aqua)
        window.isReleasedWhenClosed=false
        window.contentMinSize=CGSize(width:710,height:400)
        primary=PostalButton(title:"一键开始",target:owner,action:#selector(SnowApp.toggle))
        detail=NSTextField(labelWithString:"")
        swap=NSButton(title:"更换角色…",target:nil,action:nil)
        super.init()
        let root=NSView()
        root.wantsLayer=true;root.layer?.backgroundColor=tint(0xece6d5).cgColor
        window.contentView=root
        let header=PostalHeader()
        root.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints=false
        let scroll=NSScrollView()
        scroll.drawsBackground=false;scroll.hasVerticalScroller=true;scroll.autohidesScrollers=true
        root.addSubview(scroll);scroll.translatesAutoresizingMaskIntoConstraints=false
        let shortcuts=row([
            command("再找一次烟囱",start:true,shortcut:true){$0.visitor.restart(at:$0.elapsed)},
            command("立即降临",start:true,shortcut:true){$0.dispatchSanta()},
            command("邮差出车",start:true,shortcut:true){$0.dispatchPost()},
            command("立即铲雪",start:true,shortcut:true){$0.festival.plowNow()}
        ])
        let symbols=["house.fill","sparkles","envelope.fill","snowflake"]
        for (index,view) in shortcuts.arrangedSubviews.enumerated() {
            let button=view as! NSButton
            button.image=NSImage(systemSymbolName:symbols[index],accessibilityDescription:nil)
            (button as? WorkshopShortcut)?.ribbon=index.isMultiple(of:2) ? tint(0x29694f):tint(0x983a48)
        }
        shortcuts.distribution = .fillEqually;shortcuts.spacing=7
        let bar=NSView();bar.wantsLayer=true;bar.layer?.backgroundColor=tint(0x103f36).cgColor
        root.addSubview(bar);bar.addSubview(shortcuts)
        bar.translatesAutoresizingMaskIntoConstraints=false;shortcuts.translatesAutoresizingMaskIntoConstraints=false
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo:header.bottomAnchor),bar.widthAnchor.constraint(equalTo:root.widthAnchor),bar.centerXAnchor.constraint(equalTo:root.centerXAnchor),bar.heightAnchor.constraint(equalToConstant:44),
            shortcuts.centerXAnchor.constraint(equalTo:bar.centerXAnchor),shortcuts.centerYAnchor.constraint(equalTo:bar.centerYAnchor),shortcuts.widthAnchor.constraint(equalToConstant:674),
            header.topAnchor.constraint(equalTo:root.topAnchor),header.leadingAnchor.constraint(equalTo:root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo:root.trailingAnchor),header.heightAnchor.constraint(equalToConstant:88),
            scroll.leadingAnchor.constraint(equalTo:root.leadingAnchor),scroll.trailingAnchor.constraint(equalTo:root.trailingAnchor),
            scroll.topAnchor.constraint(equalTo:bar.bottomAnchor),scroll.bottomAnchor.constraint(equalTo:root.bottomAnchor)])
        let portrait=NSImageView()
        portrait.image=NSImage(contentsOf:owner.base.appendingPathComponent("rope-head-front.png"))
        portrait.imageScaling = .scaleProportionallyUpOrDown
        let stamp=NSView()
        stamp.wantsLayer=true;stamp.layer?.backgroundColor=tint(0xf6edd4).cgColor
        stamp.layer?.cornerRadius=28;stamp.layer?.borderColor=tint(0xbfa77b).cgColor;stamp.layer?.borderWidth=2
        header.addSubview(stamp);stamp.addSubview(portrait)
        let title=NSTextField(labelWithString:"奶龙圣诞桌面")
        title.font = .systemFont(ofSize:27,weight:.bold);title.textColor=tint(0xfff7df)
        detail.textColor=tint(0xccdecb);detail.font = .systemFont(ofSize:13,weight:.medium)
        let identity=column(spacing:4);identity.addArrangedSubview(title);identity.addArrangedSubview(detail)
        header.addSubview(identity);header.addSubview(primary)
        primary.bezelStyle = .rounded;primary.bezelColor=tint(0xf6d89c);primary.contentTintColor=ink
        primary.font = .systemFont(ofSize:14,weight:.semibold);primary.controlSize = .large;primary.keyEquivalent="\r"
        for v in [stamp,portrait,identity,primary]{v.translatesAutoresizingMaskIntoConstraints=false}
        NSLayoutConstraint.activate([stamp.leadingAnchor.constraint(equalTo:header.leadingAnchor,constant:24),stamp.centerYAnchor.constraint(equalTo:header.centerYAnchor),stamp.widthAnchor.constraint(equalToConstant:56),stamp.heightAnchor.constraint(equalToConstant:56),
            portrait.centerXAnchor.constraint(equalTo:stamp.centerXAnchor),portrait.centerYAnchor.constraint(equalTo:stamp.centerYAnchor),portrait.widthAnchor.constraint(equalToConstant:46),portrait.heightAnchor.constraint(equalToConstant:46),
            identity.leadingAnchor.constraint(equalTo:stamp.trailingAnchor,constant:14),identity.centerYAnchor.constraint(equalTo:stamp.centerYAnchor),
            primary.trailingAnchor.constraint(equalTo:header.trailingAnchor,constant:-27),primary.centerYAnchor.constraint(equalTo:header.centerYAnchor),primary.widthAnchor.constraint(equalToConstant:108)])
        let paper=FlippedPanel()
        scroll.documentView=paper;paper.translatesAutoresizingMaskIntoConstraints=false
        let left=column(spacing:8),right=column(spacing:8)
        let rows=NSStackView(views:[left,right]);rows.orientation = .horizontal;rows.alignment = .top;rows.spacing=10
        paper.addSubview(rows);rows.translatesAutoresizingMaskIntoConstraints=false
        left.setHuggingPriority(.required,for:.vertical)
        right.setHuggingPriority(.required,for:.vertical)
        NSLayoutConstraint.activate([paper.widthAnchor.constraint(equalTo:scroll.contentView.widthAnchor),rows.topAnchor.constraint(equalTo:paper.topAnchor,constant:9),rows.centerXAnchor.constraint(equalTo:paper.centerXAnchor),rows.bottomAnchor.constraint(equalTo:paper.bottomAnchor,constant:-10)])
        makeLights(left);makeWeather(left);makeGarden(left)
        makeDispatch(right);makeSanta(right);makeSnowballs(right);makeMusic(right)
        state(false,false)
        if !window.setFrameUsingName("SnowPostWorkshopV3"){window.center()}
        window.setFrameAutosaveName("SnowPostWorkshopV3")
        timer=Timer.scheduledTimer(withTimeInterval:0.1,repeats:true){[weak self] _ in
            guard let self,self.window.isVisible,!self.window.isMiniaturized,self.cfg.lights,self.cfg.lampTempo>0 else{return}
            self.sample.tick()
        }
    }
    private func column(spacing:CGFloat)->NSStackView {
        let stack=NSStackView();stack.orientation = .vertical;stack.alignment = .leading;stack.spacing=spacing
        return stack
    }
    private func row(_ views:[NSView])->NSStackView {
        let r=NSStackView(views:views);r.orientation = .horizontal;r.alignment = .centerY;r.spacing=8;return r
    }
    private func card(_ parent:NSStackView,_ name:String,_ icon:String,_ accent:NSColor)->NSStackView {
        let card=column(spacing:5)
        card.wantsLayer=true;card.layer?.backgroundColor=tint(0xfffbef).cgColor;card.layer?.cornerRadius=11
        card.layer?.borderWidth=1;card.layer?.borderColor=tint(0xcbbb99).cgColor
        card.edgeInsets=NSEdgeInsets(top:9,left:12,bottom:10,right:12)
        let badge=NSImageView()
        badge.image=NSImage(systemSymbolName:icon,accessibilityDescription:nil)
        badge.symbolConfiguration=NSImage.SymbolConfiguration(pointSize:14,weight:.semibold)
        badge.contentTintColor=accent;badge.wantsLayer=true;badge.layer?.cornerRadius=8
        badge.layer?.backgroundColor=accent.withAlphaComponent(0.11).cgColor
        badge.widthAnchor.constraint(equalToConstant:24).isActive=true;badge.heightAnchor.constraint(equalToConstant:24).isActive=true
        let label=NSTextField(labelWithString:name);label.font = .systemFont(ofSize:15,weight:.bold);label.textColor=ink
        let rule=NSBox();rule.boxType = .separator
        let ornament=NSImageView()
        let motifs=["节日灯线":5,"天气与积雪":3,"互动雪球":4,"邮局出勤":0,"圣诞树与伙伴":3,"圣诞老人降临":1,"圣诞八音盒":2]
        ornament.image=GarlandCharms.images[motifs[name] ?? 0]
        ornament.imageScaling = .scaleProportionallyUpOrDown
        ornament.widthAnchor.constraint(equalToConstant:18).isActive=true
        ornament.heightAnchor.constraint(equalToConstant:24).isActive=true
        let heading=row([badge,label,rule,ornament])
        rule.setContentHuggingPriority(.defaultLow,for:.horizontal)
        heading.widthAnchor.constraint(equalToConstant:columnWidth-24).isActive=true
        card.setHuggingPriority(.required,for:.vertical);card.addArrangedSubview(heading);card.widthAnchor.constraint(equalToConstant:columnWidth).isActive=true
        parent.addArrangedSubview(card);return card
    }
    private func makeWeather(_ parent:NSStackView) {
        let c=card(parent,"天气与积雪","cloud.snow.fill",tint(0x167e98))
        c.addArrangedSubview(row([check("窗口积雪",cfg.roof){self.cfg.roof=$0},check("Dock 积雪",cfg.dock){self.cfg.dock=$0}]))
        c.addArrangedSubview(check("移动或最小化窗口时落雪",cfg.shedOnMove){self.cfg.shedOnMove=$0})
        c.addArrangedSubview(check("全屏应用上方也下雪",cfg.fullScreenSnow){self.cfg.fullScreenSnow=$0})
        c.addArrangedSubview(check("Dock 图标放大时震落积雪",cfg.dockShake){self.cfg.dockShake=$0})
        slider(c,"降雪量",0...1,cfg.intensity,percent){self.cfg.intensity=$0}
        slider(c,"雪花大小",0.5...1.8,cfg.size,multiple){self.cfg.size=$0}
        slider(c,"风向与风力",-1...1,cfg.wind,{v in abs(v)<0.015 ? "无风":(v<0 ? "← 左 ":"右 → ")+self.percent(abs(v))}){self.cfg.wind=$0}
        slider(c,"积雪厚度",0.4...1.7,cfg.depth,multiple){self.cfg.depth=$0}
        c.addArrangedSubview(row([command("抖落积雪"){$0.festival.weather.shake()},command("来场暴雪"){$0.festival.weather.blizzard()}]))
    }
    private func makeLights(_ parent:NSStackView) {
        let c=card(parent,"节日灯线","lightbulb.led.fill",tint(0xa45909))
        sample.widthAnchor.constraint(equalToConstant:columnWidth-24).isActive=true
        sample.heightAnchor.constraint(equalToConstant:36).isActive=true;c.addArrangedSubview(sample)
        let styles=NSPopUpButton()
        styles.addItems(withTitles:GarlandStyle.allCases.map(\.name));styles.selectItem(at:cfg.garlandStyle.rawValue)
        bind(styles){self.cfg.garlandStyleIndex=styles.indexOfSelectedItem;self.sample.needsDisplay=true}
        let palette=NSPopUpButton()
        palette.addItems(withTitles:GlassLights.names);palette.selectItem(at:cfg.palette)
        bind(palette){self.cfg.palette=palette.indexOfSelectedItem;self.sample.needsDisplay=true}
        styles.setAccessibilityLabel("灯线款式");palette.setAccessibilityLabel("灯光配色")
        c.addArrangedSubview(row([styles,palette]))
        c.addArrangedSubview(row([check("显示灯串",cfg.lights){self.cfg.lights=$0;self.sample.needsDisplay=true},check("穿插圣诞挂饰",cfg.charms){self.cfg.charms=$0;self.sample.needsDisplay=true}]))
        slider(c,"装饰大小",7...23,cfg.lampDiameter,points){self.cfg.lampDiameter=$0;self.sample.needsDisplay=true}
        slider(c,"灯泡间距",24...66,cfg.lampSpacing,points){self.cfg.lampSpacing=$0;self.sample.needsDisplay=true}
        slider(c,"呼吸频率",0...1.4,cfg.lampTempo,{$0 < 0.005 ? "常亮":String(format:"%.2f Hz",$0)}){self.cfg.lampTempo=$0;self.sample.needsDisplay=true}
    }
    private func makeSnowballs(_ parent:NSStackView) {
        let c=card(parent,"互动雪球","snowflake",green)
        c.addArrangedSubview(row([check("滚雪球",cfg.rolling){self.cfg.rolling=$0},check("雪人邮差",cfg.snowPostman){self.cfg.snowPostman=$0}]))
        slider(c,"滚大速度",0.25...2.5,cfg.rollGrowth,multiple){self.cfg.rollGrowth=$0}
        c.addArrangedSubview(hint("按住窗沿积雪来回拖动就能滚雪球；点 Dock 或地面的大雪球可敲碎。"))
        c.addArrangedSubview(row([command("堆一颗雪球"){s in let yard=s.festival.play
            if let i=yard.balls.indices.first(where:{!yard.stack.contains($0)}){yard.assemble(i)}else{yard.scatter(s.elapsed)}
        },command("打雪仗"){$0.startFight()}]))
    }
    private func makeDispatch(_ parent:NSStackView) {
        let c=card(parent,"邮局出勤","truck.box.fill",tint(0xb71d3d))
        theme.addItems(withTitles:["冬日伙伴","奶龙小队"]);theme.selectItem(at:cfg.classic ? 0:1)
        bind(theme){self.cfg.classic=self.theme.indexOfSelectedItem==0;if let s=self.owner?.stage{self.owner?.applyRoles(s)}}
        swap.bezelStyle = .rounded;swap.target=self;swap.action=#selector(choose)
        c.addArrangedSubview(row([theme,swap]))
        let shells=NSPopUpButton()
        shells.addItems(withTitles:MailShell.all.map(\.name));shells.selectItem(at:cfg.postShell)
        bind(shells){self.cfg.postShell=shells.indexOfSelectedItem}
        c.addArrangedSubview(row([NSTextField(labelWithString:"车身外壳"),shells]))
        slider(c,"邮车速度",0.5...2,cfg.postSpeed,multiple){self.cfg.postSpeed=$0}
        c.addArrangedSubview(row([check("邮差自动出车",cfg.postLoop){self.cfg.postLoop=$0},interval("出车间隔",cfg.postInterval){self.cfg.postInterval=$0}]))
        let scheduled=check("铲雪车定时出动",cfg.timedPlow){self.cfg.timedPlow=$0}
        scheduled.toolTip="关闭时，点面板顶部的「立即铲雪」才会出车。"
        let delay=NSComboBox()
        delay.cell?.sendsActionOnEndEditing=true
        delay.addItems(withObjectValues:HolidaySettings.intervals.map{String(Int($0))})
        delay.stringValue=String(Int(cfg.plowInterval.rounded()))
        delay.widthAnchor.constraint(equalToConstant:72).isActive=true
        delay.setAccessibilityLabel("铲雪出车间隔（秒）")
        delay.toolTip="选择或输入 12 到 1800 秒；每趟清扫结束后重新计时。"
        bind(delay){
            if let seconds=Int(delay.stringValue.trimmingCharacters(in:.whitespaces)),(12...1800).contains(seconds) {
                self.cfg.plowInterval=CGFloat(seconds)
            }
            delay.stringValue=String(Int(self.cfg.plowInterval.rounded()))
        }
        c.addArrangedSubview(row([scheduled,NSTextField(labelWithString:"间隔"),delay,NSTextField(labelWithString:"秒")]))
        slider(c,"铲雪速度",0.5...2,cfg.plowSpeed,multiple){self.cfg.plowSpeed=$0}
    }
    private func interval(_ label:String,_ value:CGFloat,_ update:@escaping(CGFloat)->Void)->NSPopUpButton {
        let options=HolidaySettings.intervals
        let menu=NSPopUpButton()
        menu.addItems(withTitles:options.map{$0<60 ? "30 秒":"\(Int($0/60)) 分钟"})
        menu.selectItem(at:options.indices.min{abs(options[$0]-value)<abs(options[$1]-value)} ?? 0)
        bind(menu){update(options[menu.indexOfSelectedItem])}
        menu.setAccessibilityLabel(label);return menu
    }
    private func makeSanta(_ parent:NSStackView) {
        let c=card(parent,"圣诞老人降临","sparkles",tint(0xb71d3d))
        c.addArrangedSubview(row([check("自动循环",cfg.sleighLoop){self.cfg.sleighLoop=$0},interval("飞过间隔",cfg.flightInterval){self.cfg.sleighInterval=$0}]))
        c.addArrangedSubview(row([check("沿途撒礼物",cfg.autoGifts){self.cfg.autoGifts=$0},command("撒一把礼物",start:true){$0.askForGifts()}]))
        c.addArrangedSubview(hint("轻点灯线或向下拉，即可开关奶龙头顶的圣诞树光束。点雪橇可加撒礼物，礼盒可以拖动或点开。"))
    }
    private func counter(name:String,value:Int,maxValue:Int,change:@escaping(Int)->Void)->NSStackView {
        let step=NSStepper();step.minValue=0;step.maxValue=Double(maxValue);step.increment=1;step.integerValue=value
        step.setAccessibilityLabel(name)
        let label=NSTextField(labelWithString:name),count=NSTextField(labelWithString:String(value))
        label.widthAnchor.constraint(equalToConstant:66).isActive=true
        count.widthAnchor.constraint(equalToConstant:15).isActive=true
        bind(step){count.stringValue=String(step.integerValue);change(step.integerValue)}
        return row([label,count,step])
    }
    private func makeGarden(_ parent:NSStackView) {
        let c=card(parent,"圣诞树与伙伴","tree.fill",green)
        var counters=[counter(name:"圣诞树",value:cfg.treeCount,maxValue:8){self.cfg.treeCount=$0}]
        for kind in BuddyKind.allCases {
            let i=kind.rawValue
            let count=cfg.buddyCounts.indices.contains(i) ? cfg.buddyCounts[i]:0
            counters.append(counter(name:kind.name,value:count,maxValue:3){n in
                var counts=self.cfg.buddyCounts
                while counts.count<BuddyKind.allCases.count {counts.append(0)}
                counts[i]=n;self.cfg.buddyCounts=counts
            })
        }
        for i in stride(from:0,to:counters.count,by:2) {
            let pair=row(Array(counters[i..<min(i+2,counters.count)]));pair.spacing=28;c.addArrangedSubview(pair)
        }
        c.addArrangedSubview(hint("点圣诞树掉礼物，点散步的伙伴跟它打招呼。"))
        c.addArrangedSubview(command("从树上滑下来"){$0.festival.slide($0.elapsed)})
    }
    private func makeMusic(_ parent:NSStackView) {
        let c=card(parent,"圣诞八音盒","music.note.list",tint(0xa8234e))
        track.addItems(withTitles:music.names);bind(track){[weak self] in self?.changeTrack()}
        musicButton.bezelStyle = .rounded;bind(musicButton){[weak self] in self?.playMusic()}
        let local=NSButton(title:"本地音乐…",target:nil,action:nil);bind(local){[weak self] in self?.pickSong()}
        c.addArrangedSubview(row([track,musicButton,local]))
        slider(c,"音量",0...1,CGFloat(music.volume),percent){self.music.volume=Float($0)}
        c.addArrangedSubview(check("随开场播放",UserDefaults.standard.bool(forKey:"festivalMusic")){UserDefaults.standard.set($0,forKey:"festivalMusic")})
    }
    private func hint(_ text:String)->NSTextField {
        let v=NSTextField(wrappingLabelWithString:text);v.font = .systemFont(ofSize:11);v.textColor=tint(0x63716b)
        v.widthAnchor.constraint(equalToConstant:columnWidth-24).isActive=true
        return v
    }
    private func percent(_ x:CGFloat)->String {"\(Int((x*100).rounded()))%"}
    private func multiple(_ x:CGFloat)->String {String(format:"%.2f×",x)}
    private func points(_ x:CGFloat)->String {"\(Int(x.rounded())) pt"}
    private func bind(_ control:NSControl,_ fn:@escaping ()->Void){control.target=self;control.action=#selector(performAction(_:));actions[control]=fn}
    @objc private func performAction(_ sender:NSControl){actions[sender]?()}
    private func check(_ title:String,_ value:Bool,_ fn:@escaping(Bool)->Void)->NSButton {
        let b=NSButton(checkboxWithTitle:title,target:nil,action:nil);b.state=value ? .on:.off
        bind(b){fn(b.state == .on)};return b
    }
    private func command(_ title:String,start:Bool=false,shortcut:Bool=false,_ fn:@escaping(Evening)->Void)->NSButton {
        let b=shortcut ? WorkshopShortcut(title:title,target:nil,action:nil):NSButton(title:title,target:nil,action:nil);b.bezelStyle = .rounded
        bind(b){[weak self] in
            guard let owner=self?.owner else{return}
            if start && owner.stage==nil {owner.start()}
            if let s=owner.stage,!s.closing{fn(s)}
        }
        if start {launchCommands.append(b)} else {live.append(b)}
        return b
    }
    private func slider(_ parent:NSStackView,_ name:String,_ range:ClosedRange<CGFloat>,_ value:CGFloat,
                        _ format:@escaping(CGFloat)->String,_ update:@escaping(CGFloat)->Void) {
        let title=NSTextField(labelWithString:name),readout=NSTextField(labelWithString:format(value))
        title.font = .systemFont(ofSize:12,weight:.medium);title.textColor=ink
        readout.font = .monospacedDigitSystemFont(ofSize:11,weight:.semibold);readout.textColor=green
        title.widthAnchor.constraint(equalToConstant:65).isActive=true
        readout.alignment = .right;readout.widthAnchor.constraint(equalToConstant:58).isActive=true
        let s=NSSlider(value:value,minValue:range.lowerBound,maxValue:range.upperBound,target:nil,action:nil)
        s.controlSize = .small;s.trackFillColor=green;s.isContinuous=true;s.setAccessibilityLabel(name)

        bind(s){let v=CGFloat(s.doubleValue);update(v);readout.stringValue=format(v)}
        let line=row([title,s,readout]);line.widthAnchor.constraint(equalToConstant:columnWidth-24).isActive=true
        s.setContentHuggingPriority(.defaultLow,for:.horizontal);parent.addArrangedSubview(line)
    }
    @objc private func choose(){skins.popUp(positioning:nil,at:pt(0,-4),in:swap)}
    private func report(_ e:Error){NSAlert(error:e).beginSheetModal(for:window)}
    private func changeTrack(){do{try music.select(track.indexOfSelectedItem)}catch{track.selectItem(at:music.selected);report(error)};refreshMusic()}
    private func playMusic(){do{try music.toggle()}catch{report(error)};refreshMusic()}
    private func refreshMusic(){musicButton.title=music.playing ? "暂停":"播放"}
    private func pickSong(){let p=NSOpenPanel();p.allowedContentTypes=[.audio];p.beginSheetModal(for:window){[weak self] result in
        guard result == .OK,let self=self,let u=p.url else{return};do{try music.use(u);let local=music.names.count;if track.numberOfItems>local{track.removeItem(at:local)};track.addItem(withTitle:u.deletingPathExtension().lastPathComponent);track.selectItem(at:local)}catch{report(error)};refreshMusic()
    }}
    func show(){if window.isMiniaturized{window.deminiaturize(nil)};window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
    func state(_ running:Bool,_ closing:Bool){
        primary.title=closing ? "正在收摊…":running ? "一键结束":"一键开始";primary.isEnabled = !closing
        detail.stringValue=closing ? "雪地邮局  ·  正在收摊":running ? "雪地邮局  ·  营业中":"雪地邮局  ·  尚未开场"
        for c in live{c.isEnabled=running && !closing};for c in launchCommands{c.isEnabled = !closing}
        if running && !closing && !music.playing && UserDefaults.standard.bool(forKey:"festivalMusic"){playMusic()}
        if !running{music.stop();refreshMusic()}
    }
}
