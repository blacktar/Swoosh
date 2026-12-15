import Carbon
import AppKit

let names = ["Move left","Move right","Move up","Move down","Bring to main display","Bring all to main display"]
let modifiers = [cmdKey,optionKey,controlKey,shiftKey].map { Int($0) }
let standard = [123,124,126,125,36,36].enumerated().map { [$0.element,Int(cmdKey|optionKey) | ($0.offset == 5 ? Int(shiftKey):0),["←","→","↑","↓","↩","↩"][$0.offset]] as [Any] }
func label(_ k: [Any]) -> String {
    guard let m = k[1] as? Int, m != 0 else { return "Disabled" }
    return zip(modifiers.reversed(),["⇧","⌃","⌥","⌘"]).map { m & $0.0 != 0 ? $0.1 : "" }.joined() + (k[2] as! String)
}

func menuConflict(_ pid: pid_t, code: Int, flags: Int, key: String) -> Bool {
    guard AXIsProcessTrusted(), let bar: AXUIElement = readAX(AXUIElementCreateApplication(pid),"AXMenuBar") else { return false }
    let mask = (flags & cmdKey == 0 ? 8:0) | (flags & optionKey != 0 ? 2:0) | (flags & controlKey != 0 ? 4:0) | (flags & shiftKey != 0 ? 1:0)
    func scan(_ node: AXUIElement,_ depth: Int) -> Bool {
        guard depth < 10 else { return false }
        let children: [AXUIElement] = readAX(node,"AXChildren") ?? []
        for child in children {
            if let m: Int = readAX(child,"AXMenuItemCmdModifiers"), m == mask {
                let v: Int? = readAX(child,"AXMenuItemCmdVirtualKey")
                let char: String = readAX(child,"AXMenuItemCmdChar") ?? ""
                if v == code || char.uppercased() == key { return true }
            }
            if scan(child,depth+1) { return true }
        }
        return false
    }
    return scan(bar,0)
}

final class Keys {
    var refs = [Int:EventHotKeyRef]()
    var values = UserDefaults.standard.array(forKey:"bindings") as? [[Any]] ?? standard
    func set(_ i: Int,_ k: [Any], pid: pid_t? = nil) -> String? {
        let c = k[0] as! Int, m = k[1] as! Int
        if m != 0 {
            var raw: Unmanaged<CFArray>?
            guard CopySymbolicHotKeys(&raw)==noErr, let list = raw?.takeRetainedValue() as? [[String:Any]] else { return "Cannot verify system shortcuts." }
            for item in list where item["kHISymbolicHotKeyEnabled"] as? Bool == true {
                if item["kHISymbolicHotKeyCode"] as? Int == c, let f = item["kHISymbolicHotKeyModifiers"] as? Int, f & 0x1f00 == m {
                    return "Reserved by macOS."
                }
            }
            if m == cmdKey && [0,6,7,8,9,12,13,35,43,46,4,48,49].contains(c) { return "Standard Mac shortcut." }
            if refs[i] != nil && values[i][0] as? Int == c && values[i][1] as? Int == m { return nil }
            if let pid, menuConflict(pid,code:c,flags:m,key:k[2] as! String) { return "Already used by the previous app’s menu." }
            var ref: EventHotKeyRef?
            guard RegisterEventHotKey(UInt32(c),UInt32(m),EventHotKeyID(signature:0x53575348,id:UInt32(i)),GetApplicationEventTarget(),UInt32(kEventHotKeyExclusive),&ref)==noErr else { return "Shortcut unavailable or already registered." }
            if let old = refs[i] { UnregisterEventHotKey(old) }
            refs[i] = ref
        } else if let old = refs.removeValue(forKey:i) { UnregisterEventHotKey(old) }
        values[i] = k
        UserDefaults.standard.set(values,forKey:"bindings")
        return nil
    }
}
