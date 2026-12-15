import AppKit
import Carbon
import ServiceManagement

final class Swoosh: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let keys = Keys()
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    let menu = NSMenu()
    var settings: NSWindow?
    var setup: NSWindow?
    var permissionLabel: NSTextField?
    var previous: pid_t?
    var recorder: Any?
    var hint = NSTextField(labelWithString:"")
    var panels = [NSPanel]()
    var dismissal: DispatchWorkItem?
    var running = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.image = chaos()
        item.button?.toolTip = "Swöösh"
        item.menu = menu
        var type = EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _,event,_ in
            var id = EventHotKeyID()
            guard GetEventParameter(event,EventParamName(kEventParamDirectObject),EventParamType(typeEventHotKeyID),nil,MemoryLayout.size(ofValue:id),nil,&id)==noErr, id.signature==0x53575348 else { return OSStatus(eventNotHandledErr) }
            controller.run(Int(id.id))
            return noErr
        },1,&type,nil,nil)
        for i in names.indices { _ = keys.set(i,keys.values[i]) }
        refresh()
        if !AXIsProcessTrusted() {
            showSetup()
            if CommandLine.arguments.contains("--from-installer") { presentAboveInstaller() }
        }
    }

    func refresh() {
        menu.removeAllItems()
        func add(_ name:String,_ selector: Selector,_ key:String = "") -> NSMenuItem {
            let row = menu.addItem(withTitle:name,action:selector,keyEquivalent:key)
            row.target = self
            return row
        }
        _ = add("About Swöösh",#selector(about))
        menu.addItem(.separator())
        for i in names.indices {
            let suffix = keys.refs[i] == nil ? "" : "     "+label(keys.values[i])
            add(names[i]+suffix,#selector(selected(_:))).tag = i
        }
        menu.addItem(.separator())
        if !AXIsProcessTrusted() { _ = add("Set Up Accessibility…",#selector(showSetup)) }
        _ = add("Settings…",#selector(openSettings),",")
        _ = add("Quit Swöösh",#selector(quit),"q")
    }
    @objc func selected(_ sender:NSMenuItem) { run(sender.tag) }
    @objc func about() {
        NSApp.activate()
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let credits = NSMutableAttributedString(string:"GNU GPL v3 only", attributes:[.paragraphStyle:style])
        if let file = Bundle.main.url(forResource:"LICENSE", withExtension:"txt") {
            credits.addAttribute(.link, value:file, range:NSRange(location:0,length:credits.length))
        }
        NSApp.orderFrontStandardAboutPanel(options:[.applicationIcon:chaos(80), .credits:credits])
    }
    @objc func quit() { NSApp.terminate(nil) }

    func run(_ index:Int) {
        guard recorder == nil, !running else { return }
        guard AXIsProcessTrusted() else { showSetup(); return }
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let screens = NSScreen.screens.map { (frame: $0.frame, visibleFrame: $0.visibleFrame) }
        guard pid != getpid() || index == 5 else { NSSound.beep(); return }
        running = true
        DispatchQueue.global(qos:.userInitiated).async {
            let sources = moveWindows(index,pid:pid,screens:screens)
            DispatchQueue.main.async {
                self.running = false
                guard let src = sources.first else { NSSound.beep(); return }
                let frames = screens.map { CGRect(x:$0.frame.minX,y: -$0.frame.maxY,width:$0.frame.width,height:$0.frame.height) }
                let dst = index >= 4 ? 0 : Layout.next(src,index,frames)!
                self.showArrow(sources,frames,dst)
            }
        }
    }

    func showArrow(_ sources:Set<Int>,_ frames:[CGRect],_ dst:Int) {
        var directions = Set<Int>()
        for src in sources {
            let angle = atan2(frames[dst].midY-frames[src].midY,frames[dst].midX-frames[src].midX)
            directions.insert((Int((angle * 4 / .pi).rounded())+8)%8)
        }
        let next = NSScreen.screens.map { makePanel($0.visibleFrame, directions) }
        dismissal?.cancel()
        panels.forEach { $0.orderOut(nil) }
        panels = next
        panels.forEach { $0.orderFrontRegardless() }

        let hide = DispatchWorkItem { [weak self] in
            self?.panels.forEach { $0.orderOut(nil) }
            self?.panels.removeAll()
            self?.dismissal = nil
        }
        dismissal = hide
        DispatchQueue.main.asyncAfter(deadline:.now()+0.65, execute:hide)
    }

    private func makePanel(_ r:CGRect,_ directions:Set<Int>) -> NSPanel {
        let panel = NSPanel(contentRect:CGRect(x:r.midX-54,y:r.midY-54,width:108,height:108),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        // Keep the window clear around the glass, including its antialiased edge.
        panel.hasShadow = false
        let root = NSView(frame:panel.contentView!.bounds)
        panel.contentView = root
        let glass = NSGlassEffectView(frame:root.bounds.insetBy(dx:12,dy:12))
        glass.style = .regular
        glass.cornerRadius = 21
        let arrows = NSView(frame:glass.bounds)
        glass.contentView = arrows
        root.addSubview(glass)
        for d in directions {
            let name = ["right","down.right","down","down.left","left","up.left","up","up.right"][d]
            let icon = NSImageView(image:NSImage(systemSymbolName:"arrow."+name,accessibilityDescription:name)!)
            let theta = Double(d) * .pi / 4
            let radius = directions.count > 1 ? 27.0 : 0
            icon.symbolConfiguration = .init(pointSize:radius==0 ? 38:15,weight:.semibold)
            icon.sizeToFit()
            icon.setFrameOrigin(CGPoint(x:42+radius*cos(theta)-icon.frame.width/2,y:42-radius*sin(theta)-icon.frame.height/2))
            icon.contentTintColor = .labelColor
            arrows.addSubview(icon)
        }
        return panel
    }

    func stopRecording() {
        if let recorder { NSEvent.removeMonitor(recorder) }
        recorder = nil
    }
    func windowWillClose(_ notification: Notification) { stopRecording() }
    func windowDidResignKey(_ notification: Notification) { stopRecording() }

    @objc func openSettings() {
        stopRecording()
        if let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier, pid != getpid() { previous = pid }
        let window = settings ?? NSWindow(contentRect:NSRect(x:0,y:0,width:480,height:430),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        window.title = "Swöösh Settings"
        window.isReleasedWhenClosed = false
        window.delegate = self
        if settings == nil { window.center() }
        settings = window
        let content = NSView(frame:window.contentView!.bounds)
        window.contentView = content
        func put(_ v:NSView,_ x:Int,_ y:Int,_ width:Int,_ height:Int = 28) {
            v.frame = NSRect(x:x,y:y,width:width,height:height)
            content.addSubview(v)
        }
        let title = NSTextField(labelWithString:"Keyboard shortcuts")
        title.font = .boldSystemFont(ofSize:16)
        put(title,24,383,230)
        put(NSButton(title:"Restore Defaults",target:self,action:#selector(reset)),310,385,146)
        for i in names.indices {
            let y = 343-i*38
            put(NSTextField(labelWithString:names[i]),24,y+4,205,18)
            let value = label(keys.values[i])
            let button = NSButton(title:keys.refs[i] == nil && value != "Disabled" ? "Unavailable "+value : value,target:self,action:#selector(record(_:)))
            button.tag = i
            put(button,219,y,184)
            let clear = NSButton(title:"×",target:self,action:#selector(disable(_:)))
            clear.tag = i
            clear.toolTip = "Disable shortcut"
            put(clear,410,y,46)
        }
        hint = NSTextField(wrappingLabelWithString:"Click a shortcut to change it. Esc cancels recording.")
        hint.textColor = .secondaryLabelColor
        put(hint,24,109,435,36)
        let login = NSButton(checkboxWithTitle:"Launch at login",target:self,action:#selector(toggle(_:)))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        put(login,24,66,220)
        put(NSButton(title:"Accessibility Settings…",target:self,action:#selector(access)),230,66,226)
        let status = NSTextField(labelWithString:permissionText)
        permissionLabel = status
        put(status,24,24,435)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        refresh()
    }
    @objc func access() {
        endInstallerPresentation()
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt":true] as CFDictionary)
        NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    @objc func toggle(_ sender:NSButton) {
        do {
            if sender.state == .on { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { hint.stringValue = error.localizedDescription }
        sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
    @objc func disable(_ sender:NSButton) { _ = keys.set(sender.tag,[0,0,""]); openSettings() }
    @objc func reset() {
        for i in names.indices { _ = keys.set(i,[0,0,""]) }
        for i in names.indices { _ = keys.set(i,standard[i]) }
        openSettings()
    }
    @objc func record(_ sender:NSButton) {
        stopRecording()
        hint.stringValue = names[sender.tag]+" — press a shortcut with ⌘, ⌥ or ⌃."
        recorder = NSEvent.addLocalMonitorForEvents(matching:.keyDown) { event in
            self.stopRecording()
            let code = Int(event.keyCode)
            if code == 53 { self.openSettings(); return nil }
            var m = 0
            for (flag,value) in zip([NSEvent.ModifierFlags.command,.option,.control,.shift],modifiers) where event.modifierFlags.contains(flag) { m |= value }
            let key = [123:"←",124:"→",125:"↓",126:"↑",36:"↩",49:"Space",48:"⇥",51:"⌫"][code] ?? event.charactersIgnoringModifiers?.uppercased() ?? ""
            guard m & (cmdKey|optionKey|controlKey) != 0, !key.isEmpty else { self.hint.stringValue = "Include Command, Option or Control."; return nil }
            if let error = self.keys.set(sender.tag,[code,m,key],pid:self.previous) { self.hint.stringValue = error }
            else { self.openSettings() }
            return nil
        }
    }
}

let app = NSApplication.shared
let controller = Swoosh()
app.delegate = controller
app.run()
