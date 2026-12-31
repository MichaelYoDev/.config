import AppKit
import ApplicationServices

func attribute(_ node: AXUIElement, _ key: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(node, key as CFString, &value) == .success ? value : nil
}

func descendants(_ node: AXUIElement, depth: Int = 6) -> [AXUIElement] {
    guard depth > 0 else { return [] }
    let children = attribute(node, kAXChildrenAttribute) as? [AXUIElement] ?? []
    return children.flatMap { [$0] + descendants($0, depth: depth - 1) }
}

func application(_ identifier: String) -> AXUIElement? {
    guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: identifier).first else { return nil }
    let node = AXUIElementCreateApplication(app.processIdentifier)
    AXUIElementSetMessagingTimeout(node, 0.5)
    return node
}

func controlCenterNodes() -> [AXUIElement] {
    guard let center = application("com.apple.controlcenter") else { return [] }
    let windows = attribute(center, kAXWindowsAttribute) as? [AXUIElement] ?? []
    return windows.flatMap { descendants($0) }
}

func menuExtra(_ identifier: String) -> AXUIElement? {
    for owner in ["com.apple.MenuBarAgent", "com.apple.controlcenter"] {
        guard let app = application(owner), let extras = attribute(app, "AXExtrasMenuBar"),
              CFGetTypeID(extras) == AXUIElementGetTypeID() else { continue }
        let menu = unsafeDowncast(extras, to: AXUIElement.self)
        if let match = descendants(menu, depth: 4).first(where: { attribute($0, kAXIdentifierAttribute) as? String == identifier }) {
            return match
        }
    }
    return nil
}

func choices() -> [AXUIElement]? {
    let nodes = controlCenterNodes()
    guard nodes.contains(where: { attribute($0, kAXIdentifierAttribute) as? String == "focus-modes-header" }) else { return nil }
    return nodes.filter { attribute($0, kAXRoleAttribute) as? String == kAXCheckBoxRole }
}

func waitFor<Value>(_ read: () -> Value?) -> Value? {
    for _ in 0..<20 {
        if let value = read() { return value }
        Thread.sleep(forTimeInterval: 0.025)
    }
    return nil
}

func name(_ choice: AXUIElement) -> String? {
    attribute(choice, kAXDescriptionAttribute) as? String ?? attribute(choice, kAXTitleAttribute) as? String
}

func isSelected(_ choice: AXUIElement) -> Bool {
    (attribute(choice, kAXValueAttribute) as? NSNumber)?.boolValue == true
}

func press(_ node: AXUIElement) -> Bool {
    AXUIElementPerformAction(node, kAXPressAction as CFString) == .success
}

func selectFocus(_ target: String, knownModes: Set<String>) -> Bool {
    var opener: AXUIElement?
    defer {
        if let opener, !controlCenterNodes().isEmpty { _ = press(opener) }
    }

    if choices() == nil {
        if let focus = menuExtra("com.apple.menuextra.focusmode"), press(focus) {
            opener = focus
        } else if let center = menuExtra("com.apple.menuextra.controlcenter"), press(center) {
            opener = center
            guard let module = waitFor({ controlCenterNodes().first { attribute($0, kAXIdentifierAttribute) as? String == "module-FocusModes" } }),
                  AXUIElementPerformAction(module, kAXShowMenuAction as CFString) == .success else { return false }
        } else {
            return false
        }
    }

    guard let options = waitFor(choices) else { return false }
    if target == "--off" {
        let active = options.first { knownModes.contains(name($0) ?? "") && isSelected($0) }
        return active.map(press) ?? true
    }
    guard let option = options.first(where: { name($0) == target }) else { return false }
    return isSelected(option) || press(option)
}

let checkingAccess = CommandLine.arguments.dropFirst().first == "--check-access"
guard AXIsProcessTrusted() else {
    if !checkingAccess {
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }
    print("Allow Accessibility in Settings")
    exit(1)
}
if checkingAccess {
    print("OK")
    exit(0)
}
guard let target = CommandLine.arguments.dropFirst().first,
      selectFocus(target, knownModes: Set(CommandLine.arguments.dropFirst(2))) else {
    print("Could not change Focus")
    exit(1)
}
print("OK")
