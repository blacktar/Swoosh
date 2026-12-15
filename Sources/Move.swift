import AppKit

func readAX<T>(_ element: AXUIElement,_ key: String) -> T? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element,key as CFString,&value) == .success else { return nil }
    return value as? T
}

enum MoveResult {
    case moved(Set<Int>)
    case boundary
    case failed
}

func moveWindows(_ action: Int, pid: pid_t?, screens: [(frame: CGRect, visibleFrame: CGRect)]) -> MoveResult {
    guard let main = screens.first else { return .failed }
    func flip(_ rect: CGRect) -> CGRect {
        Layout.flip(rect,top:main.frame.maxY)
    }
    let frames = screens.map { flip($0.frame) }
    let areas = screens.map { flip($0.visibleFrame) }
    var windows = [AXUIElement]()
    if action == 5 {
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular && !app.isHidden && app.processIdentifier != getpid() {
            let client = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(client,0.25)
            let list: [AXUIElement] = readAX(client,"AXWindows") ?? []
            windows += list.filter { readAX($0,"AXSubrole") == "AXStandardWindow" }
        }
    } else if let pid, let window: AXUIElement = readAX(AXUIElementCreateApplication(pid),"AXFocusedWindow") {
        windows = [window]
    }
    var targets = Set<Int>()
    for w in windows {
        AXUIElementSetMessagingTimeout(w,0.3)
        guard readAX(w,"AXMinimized") != true, readAX(w,"AXFullScreen") != true,
              let p: AXValue = readAX(w,"AXPosition"), let s: AXValue = readAX(w,"AXSize") else { continue }
        var point = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(p,.cgPoint,&point), AXValueGetValue(s,.cgSize,&size) else { continue }
        let rect = CGRect(origin:point,size:size)
        let src = Layout.source(rect,frames)
        guard let dst = action >= 4 ? 0 : Layout.next(src,action,frames) else { return .boundary }
        guard dst != src else { continue }
        let a = areas[src], b = areas[dst]
        let maximized = abs(rect.minX-a.minX)<3 && abs(rect.minY-a.minY)<3 && abs(size.width-a.width)<3 && abs(size.height-a.height)<3
        let result = maximized ? b : Layout.place(rect,from:a,to:b)
        var newSize = result.size, origin = result.origin
        let position = AXValueCreate(.cgPoint,&origin)!
        if newSize != size && newSize.width <= size.width && newSize.height <= size.height {
            AXUIElementSetAttributeValue(w,"AXSize" as CFString,AXValueCreate(.cgSize,&newSize)!)
        }
        guard AXUIElementSetAttributeValue(w,"AXPosition" as CFString,position) == .success else { continue }
        if newSize != size {
            AXUIElementSetAttributeValue(w,"AXSize" as CFString,AXValueCreate(.cgSize,&newSize)!)
            AXUIElementSetAttributeValue(w,"AXPosition" as CFString,position)
        }
        if let actual: AXValue = readAX(w,"AXPosition"), AXValueGetValue(actual,.cgPoint,&point),
           Layout.source(CGRect(origin:point,size:newSize),frames)==dst { targets.insert(src) }
    }
    return targets.isEmpty ? .failed : .moved(targets)
}
