import AppKit
import SpriteKit

struct Terrain {
    var street:CGFloat
    var dock:CGRect?
    var edges:[RoofEdge]
    var menuInset:CGFloat
    var roof:CGRect?
    var perch:CGPoint
    var hanging:Bool
    var frontFullScreen = false
    var dockMagnifies = false
    var windowFrames = [UInt32:CGRect]()
    static func measure(_ screen:NSScreen)->Terrain{
        let frame=screen.frame,w=frame.width,h=frame.height
        let inset=screen.visibleFrame.minY-frame.minY
        let prefs=UserDefaults.standard.persistentDomain(forName:"com.apple.dock") ?? [:]
        let dock=DockEdge.read(screen:screen,inset:inset,prefs:prefs)
        let street=dock?.maxY ?? max(4,inset)
        let primary=NSScreen.screens.first?.frame.maxY ?? h
        let all=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],0) as? [[String:Any]] ?? []
        let windows=windowSurfaces(screen:screen,windows:all),menuInset=frame.maxY-screen.visibleFrame.maxY
        let dockMagnifies=(prefs["magnification"] as? NSNumber)?.boolValue ?? false
        let frontPID=NSWorkspace.shared.frontmostApplication?.processIdentifier
        let menuLevel=Int(CGWindowLevelForKey(.mainMenuWindow))
        let hasFullscreenBar=all.contains { item in
            guard item[kCGWindowOwnerPID as String] as? Int32 == frontPID,
                  item[kCGWindowLayer as String] as? Int == menuLevel+2,
                  let b=item[kCGWindowBounds as String] as? NSDictionary,let r=CGRect(dictionaryRepresentation:b) else{return false}
            return abs(r.minX-frame.minX)<3 && abs(r.width-w)<4 && abs(primary-r.minY-frame.maxY)<3 && r.height<60
        }
        let full=all.contains { item in
            guard let frontPID,item[kCGWindowOwnerPID as String] as? Int32 == frontPID,
                  item[kCGWindowLayer as String] as? Int == 0,let b=item[kCGWindowBounds as String] as? NSDictionary,
                  let r=CGRect(dictionaryRepresentation:b) else{return false}
            let local=CGRect(x:r.minX-frame.minX,y:primary-r.maxY-frame.minY,width:r.width,height:r.height)
            let topGap=h-local.maxY
            let spansDisplay=abs(local.minX)<3 && abs(local.minY)<3 && abs(local.width-w)<4
            // On camera-housing displays a native fullscreen Space can end just below the notch.
            let belowCamera=screen.safeAreaInsets.top>0 && abs(topGap-screen.safeAreaInsets.top)<3
                && (hasFullscreenBar || NSApp.currentSystemPresentationOptions.contains(.fullScreen)
                    || (inset<3 && !(prefs["autohide"] as? Bool ?? false)))
            return spansDisplay && (abs(topGap)<4 || belowCamera)
        }
        for window in all {
            guard window[kCGWindowLayer as String] as? Int == 0,
                  (window[kCGWindowOwnerPID as String] as? Int32) != ProcessInfo.processInfo.processIdentifier,
                  (window[kCGWindowAlpha as String] as? Double ?? 1)>0.1,
                  let data=window[kCGWindowBounds as String] as? NSDictionary,let box=CGRect(dictionaryRepresentation:data) else{continue}
            let r=CGRect(x:box.minX-frame.minX,y:primary-box.maxY-frame.minY,width:box.width,height:box.height)
            let visible=CGRect(origin:.zero,size:frame.size).intersection(r)
            guard visible.width>200,visible.height>110,r.maxY<h+2,r.maxY>street+90 else{continue}
            let top=r.maxY, hang=h-top<100
            let x=hang ? min(w-46,max(40,r.maxX-37)):max(35,min(w-35,visible.minX+min(visible.width*0.33,178)))
            return Terrain(street:street,dock:dock,edges:windows.edges,menuInset:menuInset,roof:visible,perch:pt(x,hang ? top-85:top+2),hanging:hang,frontFullScreen:full,dockMagnifies:dockMagnifies,windowFrames:windows.frames)
        }
        return Terrain(street:street,dock:dock,edges:windows.edges,menuInset:menuInset,roof:nil,perch:pt(w*0.22,street+2),hanging:false,frontFullScreen:full,dockMagnifies:dockMagnifies,windowFrames:windows.frames)
    }
}
final class TargetView:NSView {
    var action:(()->Void)?
    var drag:((CGPoint,Bool)->Void)?
    var grab:((CGPoint)->Void)?
    private var pressed=CGPoint.zero,moved=false
    private func pointer(_ event:NSEvent)->CGPoint {
        event.window?.convertPoint(toScreen:event.locationInWindow) ?? NSEvent.mouseLocation
    }
    override func mouseDragged(with event:NSEvent){
        guard let drag else{return}
        let p=pointer(event)
        guard moved || hypot(p.x-pressed.x,p.y-pressed.y)>=2.5 else{return}
        moved=true;drag(p,false)
    }
    override func mouseUp(with event:NSEvent){
        if let drag {if moved{drag(pointer(event),true)}else{action?()}}
    }
    override func acceptsFirstMouse(for event:NSEvent?)->Bool{true}
    override func mouseDown(with event:NSEvent){
        pressed=pointer(event);moved=false;grab?(pressed);if drag==nil{action?()}
    }
    override func draw(_ dirtyRect:NSRect){NSColor.black.withAlphaComponent(0.012).setFill();dirtyRect.fill()}
}
func snowPanel(_ f:CGRect,level:NSWindow.Level,pass:Bool)->NSPanel{
    let w=NSPanel(contentRect:f,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    w.level=level;w.isOpaque=false;w.backgroundColor = .clear;w.hasShadow=false;w.isReleasedWhenClosed=false
    w.ignoresMouseEvents=pass;w.hidesOnDeactivate=false;w.isFloatingPanel=true;w.becomesKeyOnlyIfNeeded=true
    w.level=level;w.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
    w.animationBehavior = .none;w.setFrame(f,display:false);return w
}
enum Hit:String,CaseIterable {case post,child,elf,santa,letter,tree,climber,slider,ball0,ball1,ball2,snowman,roller
    static let balls:[Hit]=[.ball0,.ball1,.ball2]}
final class Targets {
    private var items=[Hit:NSPanel]()
    private var objects=[ObjectIdentifier:NSPanel]()
    private var seen=Set<ObjectIdentifier>()
    var onGrab:((Int,CGPoint)->Void)?
    var onDrag:((Int,CGPoint,Bool)->Void)?
    let origin:CGPoint
    init(screen:NSScreen,onClick:@escaping(Hit)->Void){
        origin=screen.frame.origin
        for hit in Hit.allCases{
            let p=snowPanel(.zero,level:NSWindow.Level(rawValue:NSWindow.Level.statusBar.rawValue-1),pass:false)
            let v=TargetView();v.action={onClick(hit)};if let i=(Hit.balls+[.roller]).firstIndex(of:hit){
                v.grab={[weak self] p in guard let self else{return}; self.onGrab?(i,pt(p.x-self.origin.x,p.y-self.origin.y))}
                v.drag={[weak self] p,end in guard let self=self else{return};self.onDrag?(i,pt(p.x-self.origin.x,p.y-self.origin.y),end)}};p.contentView=v;items[hit]=p
        }
    }
    func place(_ hit:Hit,_ rect:CGRect?){
        guard let w=items[hit] else{return}
        guard let r=rect,r.width>2,r.height>2 else{if w.isVisible{w.orderOut(nil)};return}
        let f=r.offsetBy(dx:origin.x,dy:origin.y).integral
        if w.frame != f{w.setFrame(f,display:false)};if !w.isVisible{w.orderFrontRegardless()}
    }
    func object(_ object:AnyObject,rect:CGRect,click:@escaping()->Void,grab:((CGPoint)->Void)?=nil,drag:((CGPoint,Bool)->Void)?=nil) {
        let key=ObjectIdentifier(object)
        guard !rect.isEmpty else{return}
        seen.insert(key)
        let panel:NSPanel
        if let existing=objects[key] {panel=existing}
        else {
            panel=snowPanel(.zero,level:NSWindow.Level(rawValue:NSWindow.Level.statusBar.rawValue-1),pass:false)
            panel.contentView=TargetView();objects[key]=panel
        }
        guard let view=panel.contentView as? TargetView else{return}
        view.action=click;view.grab=grab.map{ action in { [origin] p in action(pt(p.x-origin.x,p.y-origin.y))} }
        view.drag=drag.map { action in { [origin] p,end in action(pt(p.x-origin.x,p.y-origin.y),end) } }
        let frame=rect.offsetBy(dx:origin.x,dy:origin.y).integral
        if panel.frame != frame {panel.setFrame(frame,display:false)}
        if !panel.isVisible {panel.orderFrontRegardless()}
    }
    func finishObjects(){
        for id in objects.keys.filter({!seen.contains($0)}) {objects.removeValue(forKey:id)?.close()}
        seen.removeAll(keepingCapacity:true)
    }
    func hide(){for v in items.values{v.orderOut(nil)};for v in objects.values{v.orderOut(nil)}}
    func close(){for v in items.values{v.close()};items.removeAll();for v in objects.values{v.close()};objects.removeAll()}

}

// Read the Dock list from Accessibility when the user has already enabled it.
// The public work area supplies its height even without that permission.
enum DockEdge {
    static func read(screen:NSScreen,inset:CGFloat,prefs:[String:Any])->CGRect? {
        let side=prefs["orientation"] as? String ?? "bottom",f=screen.frame
        guard side=="bottom",inset>5 else{return nil}
        if AXIsProcessTrusted(),let dock=NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.dock").first {
            let ax=AXUIElementCreateApplication(dock.processIdentifier)
            AXUIElementSetMessagingTimeout(ax,0.06)
            func attr(_ item:AXUIElement,_ key:String)->CFTypeRef? {
                var value:CFTypeRef?;return AXUIElementCopyAttributeValue(item,key as CFString,&value) == .success ? value:nil
            }
            let lists=attr(ax,kAXChildrenAttribute) as? [AXUIElement] ?? []
            for list in lists {
                let entries=attr(list,kAXChildrenAttribute) as? [AXUIElement] ?? []
                var box=CGRect.null
                for item in entries {
                    guard let pos=attr(item,kAXPositionAttribute),let sz=attr(item,kAXSizeAttribute),CFGetTypeID(pos)==AXValueGetTypeID(),CFGetTypeID(sz)==AXValueGetTypeID() else{continue}
                    var a=CGPoint.zero,b=CGSize.zero
                    guard AXValueGetValue(pos as! AXValue,.cgPoint,&a),AXValueGetValue(sz as! AXValue,.cgSize,&b) else{continue}
                    let y=(NSScreen.screens.first?.frame.maxY ?? f.maxY)-a.y-b.height
                    guard abs(y-f.minY)<inset+5,b.width>1,b.width<f.width/5 else{continue}
                    box=box.union(CGRect(x:a.x-f.minX,y:0,width:b.width,height:1))
                }
                if box.width>70,box.minX>=0,box.maxX<=f.width{return CGRect(x:box.minX,y:0,width:box.width,height:max(2,inset-2))}
            }
        }
        let icons=["persistent-apps","persistent-others","recent-apps"].reduce(2){$0+((prefs[$1] as? [Any])?.count ?? 0)}
        let tile=min(CGFloat(prefs["tilesize"] as? Double ?? 48),max(16,inset-10))
        let width=min(f.width-16,CGFloat(icons)*(tile+4)+8)
        let pin=prefs["pinning"] as? String
        let x=pin=="start" ? 8:pin=="end" ? f.width-width-8:(f.width-width)/2
        return CGRect(x:x,y:0,width:width,height:inset-2)
    }
}
