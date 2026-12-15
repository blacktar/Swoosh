import AppKit

extension Swoosh {
    var permissionText: String {
        AXIsProcessTrusted() ? "Accessibility access granted" : "Allow Swöösh in Accessibility to move windows."
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        permissionLabel?.stringValue = permissionText
        if setup?.isVisible == true { renderSetup() }
        refresh()
    }

    @objc func showSetup() {
        if setup == nil {
            let window = NSWindow(contentRect:NSRect(x:0,y:0,width:480,height:326),
                                  styleMask:[.titled,.closable],backing:.buffered,defer:false)
            window.title = "Set Up Swöösh"
            window.isReleasedWhenClosed = false
            window.center()
            setup = window
        }
        renderSetup()
        NSApp.activate()
        setup?.makeKeyAndOrderFront(nil)
    }

    // Installer can take focus again when it advances to its conclusion.
    // Keep Setup above it only while Installer or Swöösh is in front.
    func presentAboveInstaller() {
        guard let window = setup else { return }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector:#selector(frontAppChanged(_:)),
            name:NSWorkspace.didActivateApplicationNotification, object:nil)
        NotificationCenter.default.addObserver(self, selector:#selector(setupClosing(_:)),
            name:NSWindow.willCloseNotification, object:window)
        window.level = .floating
        window.orderFrontRegardless()
    }

    @objc private func frontAppChanged(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.processIdentifier != getpid() else { return }
        if app.bundleIdentifier == "com.apple.installer" {
            setup?.orderFrontRegardless()
        } else {
            endInstallerPresentation()
        }
    }

    @objc private func setupClosing(_ note: Notification) { endInstallerPresentation() }

    @objc func endInstallerPresentation() {
        guard let window = setup, window.level == .floating else { return }
        window.level = .normal
        NSWorkspace.shared.notificationCenter.removeObserver(self,
            name:NSWorkspace.didActivateApplicationNotification, object:nil)
        NotificationCenter.default.removeObserver(self, name:NSWindow.willCloseNotification, object:window)
    }

    @objc func renderSetup() {
        guard let window = setup else { return }
        let allowed = AXIsProcessTrusted()
        let view = NSView(frame:window.contentView!.bounds)
        window.contentView = view
        let mark = NSImageView(image:chaos(48))
        mark.frame = NSRect(x:216,y:254,width:48,height:48)
        view.addSubview(mark)
        func line(_ text:String,_ y:Int,_ height:Int,_ size:CGFloat) {
            let label = NSTextField(wrappingLabelWithString:text)
            label.font = .systemFont(ofSize:size,weight:size > 16 ? .semibold : .regular)
            label.alignment = .center
            label.frame = NSRect(x:24,y:y,width:432,height:height)
            view.addSubview(label)
        }
        line(allowed ? "Swöösh is ready" : "Allow Swöösh to move windows",210,32,21)
        line(allowed ? "Accessibility access granted. Select a window in another app and use a shortcut from the Swöösh menu." : "Swöösh needs Accessibility access to find and move windows in other apps. It works entirely on this Mac.",148,55,14)
        line(allowed ? "Use the four-arrow icon in the menu bar to change shortcuts." : "In Privacy & Security → Accessibility, turn on Swöösh. If it’s missing, click + and select this copy of Swöösh. Return here to check access.",67,72,13)
        func button(_ title:String,_ action:Selector,_ x:Int,_ width:Int) -> NSButton {
            let b = NSButton(title:title,target:self,action:action)
            b.frame = NSRect(x:x,y:20,width:width,height:32)
            view.addSubview(b)
            return b
        }
        if allowed {
            button("Done",#selector(finishSetup),332,124).keyEquivalent = "\r"
        } else {
            button("Later",#selector(finishSetup),16,82).keyEquivalent = "\u{1b}"
            _ = button("Check Again",#selector(checkAgain),101,125)
            button("Open Accessibility Settings…",#selector(access),228,238).keyEquivalent = "\r"
        }
    }

    @objc func checkAgain() {
        renderSetup()
        refresh()
        if !AXIsProcessTrusted() {
            let alert = NSAlert()
            alert.messageText = "Access is still off"
            alert.informativeText = "Make sure the switch is on for this copy of Swöösh. If macOS asks you to quit and reopen Swöösh, follow that prompt."
            if let setup { alert.beginSheetModal(for:setup) }
        }
    }

    @objc func finishSetup() { setup?.close() }
}
