import AppKit
import SpriteKit
import UniformTypeIdentifiers

final class SnowApp:NSObject,NSApplicationDelegate,NSMenuDelegate {
    let menu=NSMenu()
    var controls:Control?
    var status:NSStatusItem!,display:NSPanel?,stage:Evening?,targets:Targets?,view:SKView?
    var screenID:NSObjectProtocol?,spaceID:NSObjectProtocol?,endItem:NSMenuItem!,waitingQuit=false
    let base=Bundle.main.resourceURL!.appendingPathComponent("MilkDragon")
    let roleNames:[Costume:String]=[.post:"邮差",.elf:"精灵",.child:"小孩",.santa:"圣诞老人"]
    private lazy var defaultSkin=Skin(url:base)
    private var roleChoices:[(String,String)] {
        Costume.allCases.map{($0.rawValue,roleNames[$0]!)} + DragonOutfit.allCases.map{($0.key,$0.name)}
    }
    func applicationDidFinishLaunching(_ notification:Notification){
        NSApp.setActivationPolicy(.regular)
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength);status.button?.image=NSImage(systemSymbolName:"snowflake",accessibilityDescription:"奶龙圣诞桌面")
        status.button?.imagePosition = .imageLeading;status.button?.target=self;status.button?.action=#selector(statusClick)
        status.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
        endItem=menu.addItem(withTitle:"一键开始",action:#selector(toggle),keyEquivalent:"");endItem.target=self
        let skinMenu=NSMenu();for (key,title) in [("all","全体角色")]+roleChoices {
            let m=skinMenu.addItem(withTitle:title+"…",action:#selector(change(_:)),keyEquivalent:"");m.target=self;m.representedObject=key
        }
        skinMenu.addItem(.separator());let reset=skinMenu.addItem(withTitle:"恢复原版奶龙",action:#selector(restore),keyEquivalent:"");reset.target=self
        let skin=menu.addItem(withTitle:"更换角色",action:nil,keyEquivalent:"");skin.submenu=skinMenu
        menu.addItem(.separator());let quit=menu.addItem(withTitle:"收摊并退出",action:#selector(quitApp),keyEquivalent:"q");quit.target=self
        screenID=NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main){[weak self] _ in self?.screenChanged()}
        spaceID=NSWorkspace.shared.notificationCenter.addObserver(forName:NSWorkspace.activeSpaceDidChangeNotification,object:nil,queue:.main){[weak self] _ in self?.screenChanged()}
        controls=Control(owner:self,skins:skinMenu)
        let show=NSMenuItem(title:"打开控制窗口",action:#selector(showControl),keyEquivalent:"");show.target=self;menu.insertItem(show,at:0)
        let bar=NSMenu(),appEntry=NSMenuItem();bar.addItem(appEntry)
        let appMenu=NSMenu();appEntry.submenu=appMenu
        let item=appMenu.addItem(withTitle:"打开控制窗口",action:#selector(showControl),keyEquivalent:"1");item.target=self
        let exit=appMenu.addItem(withTitle:"收摊并退出",action:#selector(quitApp),keyEquivalent:"q");exit.target=self;NSApp.mainMenu=bar
        label("开场");controls?.show()
    }
    @objc func showControl(){controls?.show()}
    @objc func statusClick(){
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control)==true {
            guard let b=status.button else{return};menu.popUp(positioning:nil,at:pt(0,b.bounds.minY-4),in:b)
        }else{showControl()}
    }
    func label(_ s:String){status.button?.title=" "+s;status.button?.toolTip="点这里打开控制窗口；右键显示菜单";endItem.title=s=="开场" ? "一键开始":"一键结束";controls?.state(stage != nil,stage?.closing ?? false)}
    func applyRoles(_ scene:Evening) {
        guard let base=defaultSkin else{return}
        var packs=[String:Skin]()
        func saved(_ key:String)->Skin? {
            guard let path=UserDefaults.standard.string(forKey:"skin."+key) else{return nil}
            if let pack=packs[path]{return pack}
            packs[path]=Skin(url:URL(fileURLWithPath:path))
            return packs[path]
        }
        func outfit(_ role:DragonOutfit)->Skin {
            (saved(role.key) ?? base).wearing(role)
        }
        let winter=HolidaySettings.shared.classic
        let post=saved(Costume.post.rawValue) ?? (winter ? outfit(.snowCourier):base)
        let child=saved(Costume.child.rawValue) ?? (winter ? outfit(.penguin):base)
        let elf=saved(Costume.elf.rawValue) ?? base
        scene.visitor.setSkin(outfit(.ropeSanta))
        scene.post.skin=post;scene.kids.forEach{$0.skin=child}
        scene.festival.climber.skin=elf;scene.festival.slider.skin=child
        let deer=saved(DragonOutfit.deer.key)?.wearing(.deer)
        scene.festival.dressCompanions(elf:elf,deer:deer,outfit:outfit)
        scene.festival.play.postman.setSkin(outfit(.snowCourier))
        scene.festival.play.setHead(outfit(.snowHead))
        scene.sleigh.setRider(saved(Costume.santa.rawValue))
        scene.sleigh.scouts.forEach{$0.skin=elf}
        scene.sleigh.team.forEach{$0.setSkin(deer)}
    }
    func start(){
        guard stage==nil,let scr=(NSScreen.screens.first{$0.frame.contains(NSEvent.mouseLocation)} ?? NSScreen.main),let skin=defaultSkin else{return}
        let scene=Evening(screen:scr,skin:skin);applyRoles(scene)
        let out=snowPanel(scr.frame,level:NSWindow.Level(rawValue:NSWindow.Level.statusBar.rawValue-2),pass:true)
        let v=SKView(frame:CGRect(origin:.zero,size:scr.frame.size));v.allowsTransparency=true;v.layer?.isOpaque=false;v.preferredFramesPerSecond=48;v.ignoresSiblingOrder=false
        out.contentView=v;out.setFrame(scr.frame,display:false);out.orderFrontRegardless()
        let taps=Targets(screen:scr){[weak scene] id in
            guard let scene=scene else{return};let p=NSEvent.mouseLocation
            scene.touch(id,at:pt(p.x-scene.screen.frame.minX,p.y-scene.screen.frame.minY))
        }
        taps.onGrab={[weak scene] i,p in scene?.festival.play.grab(i,p)}
        taps.onDrag={[weak scene] i,p,end in guard let s=scene,!s.closing else{return};s.festival.play.drag(i,p,end:end)}
        scene.targets=taps;scene.finished={[weak self] in DispatchQueue.main.async{self?.finish()}}
        stage=scene;targets=taps;view=v;display=out;v.presentScene(scene);label("收摊")
    }
    @objc func toggle(){if let s=stage{if !s.closing {s.stop();label("回家中")}}else{start()}}
    func finish(){
        guard let s=stage else{return};s.finished=nil;targets?.close();targets=nil;s.targets=nil;view?.isPaused=true;view?.presentScene(nil);display?.orderOut(nil);display?.close()
        display=nil;stage=nil;view=nil;label("开场");if waitingQuit{NSApp.terminate(nil)}
    }
    func screenChanged(){guard let s=stage else{return}
        guard let screen=NSScreen.screens.first(where:{$0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber == s.screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber}),screen.frame==display?.frame else {
            let restart = !s.closing;finish();if restart{start()};return
        };s.screen=screen
    }
    @objc func quitApp(){waitingQuit=true;if stage==nil{NSApp.terminate(nil)}else if stage?.closing==false{toggle()}}
    @objc func restore(){
        HolidaySettings.shared.classic=false;controls?.theme.selectItem(at:1)
        for (key,_) in roleChoices {UserDefaults.standard.removeObject(forKey:"skin."+key)}
        if let scene=stage{applyRoles(scene)}
    }
    @objc func change(_ sender:NSMenuItem){
        guard let key=sender.representedObject as? String else{return}
        let picker=NSOpenPanel();picker.title="选择透明 PNG 或含 idle.png 的动作文件夹";picker.canChooseDirectories=true;picker.canChooseFiles=true;picker.allowsMultipleSelection=false;picker.allowedContentTypes=[.png,.folder]
        NSApp.activate(ignoringOtherApps:true);guard picker.runModal() == .OK,let url=picker.url else{return}
        guard Skin(url:url) != nil else{let a=NSAlert();a.messageText="请选一张 PNG，或含 idle.png 的动作文件夹。";a.runModal();return}
        let fm=FileManager.default,library=fm.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("SnowPost/Characters")
        let dest=library.appendingPathComponent(UUID().uuidString);do{
            try fm.createDirectory(at:dest,withIntermediateDirectories:true)
            var dir:ObjCBool=false;_=fm.fileExists(atPath:url.path,isDirectory:&dir)
            if dir.boolValue{for name in Pose.allCases.map(\.rawValue)+["drive","santa-seated","rope-puzzled"]+ClimbingSkin.files+DragonOutfit.allCases.map(\.rawValue){let p=url.appendingPathComponent(name+".png");if fm.fileExists(atPath:p.path){try fm.copyItem(at:p,to:dest.appendingPathComponent(p.lastPathComponent))}}}
            else{try fm.copyItem(at:url,to:dest.appendingPathComponent("idle.png"))}
            for (role,_) in roleChoices where key=="all" || key==role {UserDefaults.standard.set(dest.path,forKey:"skin."+role)}
            if let scene=stage{applyRoles(scene)}
        }catch{try? fm.removeItem(at:dest);NSAlert(error:error).runModal()}
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool{controls?.show();return true}
}
let app=NSApplication.shared,delegate=SnowApp();app.delegate=delegate;app.run()
