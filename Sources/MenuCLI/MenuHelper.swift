import Foundation
import ApplicationServices
import AppKit

// Define missing constants if needed
private let kAXMenuAttribute = "AXMenu" as CFString

// Execution methods enum
enum ExecutionMethod: String, CaseIterable {
    case pick = "pick"
    case showAndPick = "show-and-pick"
    case keyboard = "keyboard"
    case selector = "selector"
    case click = "click"
}

class MenuHelper {
    // Verbose mode for debugging
    var verbose: Bool = false {
        didSet {
            // Propagate verbose setting to helper instances
            keyboardHelper.verbose = verbose
        }
    }
    
    // Performance tuning parameters (reduced delays)
    var menuOpenDelay: TimeInterval = 0.05 // Reduced from 0.2-0.3
    var escapeKeyDelay: TimeInterval = 0.02 // Reduced from 0.1
    
    // Helper instances
    private let keyboardHelper = KeyboardHelper()
    private let nsMenuBridge = NSMenuBridge()
    private var appleScriptBridge: AppleScriptBridge?
    
    // Store app name for context
    private var currentAppName: String = ""
    
    // Check if we have accessibility permissions
    func checkAccessibilityPermissions() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }
    
    // Get application by name
    func getApplication(named appName: String) -> AXUIElement? {
        currentAppName = appName // Store for later use
        let workspace = NSWorkspace.shared
        let runningApps = workspace.runningApplications
        
        guard let app = runningApps.first(where: { 
            $0.localizedName == appName || $0.bundleIdentifier?.contains(appName) == true 
        }) else {
            return nil
        }
        
        let pid = app.processIdentifier
        return AXUIElementCreateApplication(pid)
    }
    
    // List menu items for an application
    func listMenuItems(for app: AXUIElement, recursive: Bool) {
        guard let menuBar = getMenuBar(for: app) else {
            print("Could not access menu bar")
            return
        }
        
        var menuBarItems: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(menuBar, kAXChildrenAttribute as CFString, &menuBarItems)
        
        guard result == .success, let items = menuBarItems as? [AXUIElement] else {
            print("Could not get menu bar items")
            return
        }
        
        for item in items {
            if let title = getTitle(of: item) {
                print("• \(title)")
                if recursive {
                    listSubmenuItems(of: item, indent: "  ")
                }
            }
        }
    }
    
    // List submenu items recursively
    private func listSubmenuItems(of menuItem: AXUIElement, indent: String) {
        // First try to get menu without clicking
        var menuRef: CFTypeRef?
        var menuResult = AXUIElementCopyAttributeValue(menuItem, kAXMenuAttribute as CFString, &menuRef)
        
        // If menu not accessible, try opening it first
        if menuResult != .success || menuRef == nil {
            _ = performClick(on: menuItem)
            Thread.sleep(forTimeInterval: menuOpenDelay)
            menuResult = AXUIElementCopyAttributeValue(menuItem, kAXMenuAttribute as CFString, &menuRef)
        }
        
        guard menuResult == .success, let menu = menuRef else { return }
        
        var childrenRef: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(menu as! AXUIElement, kAXChildrenAttribute as CFString, &childrenRef)
        
        guard childrenResult == .success, let children = childrenRef as? [AXUIElement] else { 
            sendEscapeKey() // Close menu if we opened it
            return 
        }
        
        for child in children {
            if let title = getTitle(of: child) {
                let enabled = isEnabled(child)
                let status = enabled ? "" : " (disabled)"
                print("\(indent)└─ \(title)\(status)")
                
                // Check if this item has a submenu
                var submenuRef: CFTypeRef?
                let submenuResult = AXUIElementCopyAttributeValue(child, kAXMenuAttribute as CFString, &submenuRef)
                if submenuResult == .success && submenuRef != nil {
                    listSubmenuItems(of: child, indent: indent + "  ")
                }
            }
        }
        
        // Close menu after listing
        sendEscapeKey()
    }
    
    // Click a menu item following a path (now with multiple execution methods)
    func clickMenuItem(app: AXUIElement, menuPath: [String], methods: [ExecutionMethod]? = nil) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        guard let menuBar = getMenuBar(for: app) else { return false }
        
        var currentElement: AXUIElement? = menuBar
        
        for (index, menuTitle) in menuPath.enumerated() {
            guard let element = currentElement else { return false }
            
            if index == 0 {
                // First level - menu bar item
                currentElement = findMenuBarItem(in: element, withTitle: menuTitle)
            } else {
                // Submenu items
                if let menuItem = currentElement {
                    // Click to open the menu if it's not the last item
                    if index == 1 {
                        _ = performClick(on: menuItem)
                        Thread.sleep(forTimeInterval: menuOpenDelay) // Wait for menu to open
                    }
                    currentElement = findMenuItem(in: menuItem, withTitle: menuTitle)
                }
            }
            
            if currentElement == nil {
                return false
            }
        }
        
        // Execute the final menu item using specified methods or all methods
        if let finalItem = currentElement {
            let methodsToTry = methods ?? ExecutionMethod.allCases
            return executeMenuItem(finalItem, methods: methodsToTry)
        }
        
        return false
    }
    
    // Non-visual menu click - attempts to execute without opening menus
    func clickMenuItemNonVisual(app: AXUIElement, menuPath: [String], methods: [ExecutionMethod]? = nil) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        // First try AppleScript for guaranteed non-visual execution
        if let appleScriptBridge = getAppleScriptBridge() {
            if verbose {
                print("  → Trying AppleScript non-visual execution")
            }
            if appleScriptBridge.clickMenuItem(appName: currentAppName, menuPath: menuPath) {
                if verbose {
                    print("  ✓ AppleScript execution succeeded")
                }
                return true
            }
        }
        
        // Try to find menu item without opening menus
        guard let menuBar = getMenuBar(for: app) else { return false }
        
        var currentElement: AXUIElement? = menuBar
        
        for (index, menuTitle) in menuPath.enumerated() {
            guard let element = currentElement else { return false }
            
            if index == 0 {
                currentElement = findMenuBarItem(in: element, withTitle: menuTitle)
            } else {
                // Try to find submenu item without clicking parent
                if let menuItem = currentElement {
                    currentElement = findMenuItemWithoutOpening(in: menuItem, withTitle: menuTitle)
                }
            }
            
            if currentElement == nil {
                if verbose {
                    print("  Could not find '\(menuTitle)' without opening menus")
                }
                // Fallback to visual method if needed
                return clickMenuItem(app: app, menuPath: menuPath, methods: methods)
            }
        }
        
        // Try to execute directly without opening menu
        if let finalItem = currentElement {
            let methodsToTry = methods ?? [.pick, .keyboard, .selector] // Prioritize non-visual methods
            return executeMenuItem(finalItem, methods: methodsToTry)
        }
        
        return false
    }
    
    // Check if a menu item exists
    func menuItemExists(app: AXUIElement, menuPath: [String]) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        guard let menuBar = getMenuBar(for: app) else { 
            if verbose {
                print("  Could not get menu bar")
            }
            return false 
        }
        
        var currentElement: AXUIElement? = menuBar
        
        for (index, menuTitle) in menuPath.enumerated() {
            guard let element = currentElement else { return false }
            
            if verbose {
                print("  Looking for: \(menuTitle) (index: \(index))")
            }
            
            if index == 0 {
                currentElement = findMenuBarItem(in: element, withTitle: menuTitle)
                if verbose {
                    print("  Found menu bar item: \(currentElement != nil)")
                }
                // Open the menu to make submenu items accessible
                if currentElement != nil && menuPath.count > 1 {
                    if verbose {
                        print("  Opening menu to access submenu items...")
                    }
                    _ = performClick(on: currentElement!)
                    Thread.sleep(forTimeInterval: menuOpenDelay) // Wait for menu to open
                }
            } else {
                if let menuItem = currentElement {
                    if verbose {
                        print("  Looking for submenu item: \(menuTitle)")
                    }
                    currentElement = findMenuItemWithForceOpen(in: menuItem, withTitle: menuTitle)
                    if verbose {
                        print("  Found submenu item: \(currentElement != nil)")
                    }
                }
            }
            
            if currentElement == nil {
                // Close menu if we opened it
                if index == 0 && menuPath.count > 1 {
                    sendEscapeKey()
                }
                return false
            }
        }
        
        // Close menu if we opened it
        if menuPath.count > 1 {
            sendEscapeKey()
        }
        
        return currentElement != nil && isEnabled(currentElement!)
    }
    
    // MARK: - Helper Methods
    
    func getMenuBar(for app: AXUIElement) -> AXUIElement? {
        var menuBarRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(app, kAXMenuBarAttribute as CFString, &menuBarRef)
        
        guard result == .success else { return nil }
        return menuBarRef as! AXUIElement?
    }
    
    func getTitle(of element: AXUIElement) -> String? {
        var titleRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &titleRef)
        
        guard result == .success else { return nil }
        return titleRef as? String
    }
    
    // Check if menu item has submenu
    func hasSubmenu(_ element: AXUIElement) -> Bool {
        var menuRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXMenuAttribute as CFString, &menuRef)
        return result == .success && menuRef != nil
    }
    
    // Get submenu items
    func getSubmenuItems(of element: AXUIElement) -> [AXUIElement] {
        var menuRef: CFTypeRef?
        let menuResult = AXUIElementCopyAttributeValue(element, kAXMenuAttribute as CFString, &menuRef)
        
        guard menuResult == .success, let menu = menuRef else { return [] }
        
        var childrenRef: CFTypeRef?
        let childrenResult = AXUIElementCopyAttributeValue(menu as! AXUIElement, kAXChildrenAttribute as CFString, &childrenRef)
        
        guard childrenResult == .success, let children = childrenRef as? [AXUIElement] else { return [] }
        
        return children
    }
    
    // Get menu bar items
    func getMenuBarItems(of menuBar: AXUIElement) -> [AXUIElement] {
        var childrenRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(menuBar, kAXChildrenAttribute as CFString, &childrenRef)
        
        guard result == .success, let children = childrenRef as? [AXUIElement] else { return [] }
        
        return children
    }
    
    // Find menu item (public version for StateAwareMenuHelper)
    func findMenuItem(app: AXUIElement, menuPath: [String]) -> AXUIElement? {
        guard !menuPath.isEmpty else { return nil }
        guard let menuBar = getMenuBar(for: app) else { return nil }
        
        var currentElement: AXUIElement? = menuBar
        
        for (index, menuTitle) in menuPath.enumerated() {
            guard let element = currentElement else { return nil }
            
            if index == 0 {
                currentElement = findMenuBarItem(in: element, withTitle: menuTitle)
            } else {
                if let menuItem = currentElement {
                    currentElement = findMenuItemWithoutOpening(in: menuItem, withTitle: menuTitle)
                    if currentElement == nil {
                        // Try with opening if needed
                        currentElement = findMenuItem(in: menuItem, withTitle: menuTitle)
                    }
                }
            }
            
            if currentElement == nil {
                return nil
            }
        }
        
        return currentElement
    }
    
    // Check if menu item is enabled (made public)
    func isMenuItemEnabled(_ element: AXUIElement) -> Bool {
        return isEnabled(element)
    }
    
    private func isEnabled(_ element: AXUIElement) -> Bool {
        var enabledRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXEnabledAttribute as CFString, &enabledRef)
        
        guard result == .success, let enabled = enabledRef as? NSNumber else { return true }
        return enabled.boolValue
    }
    
    private func findMenuBarItem(in menuBar: AXUIElement, withTitle title: String) -> AXUIElement? {
        var childrenRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(menuBar, kAXChildrenAttribute as CFString, &childrenRef)
        
        guard result == .success, let children = childrenRef as? [AXUIElement] else { return nil }
        
        // Get all possible variations of the title
        let titleVariations = normalizeMenuTitle(title)
        
        for child in children {
            if let itemTitle = getTitle(of: child) {
                // Check if item title matches any variation
                for variation in titleVariations {
                    if itemTitle == variation {
                        if verbose && variation != title {
                            print("    Matched '\(itemTitle)' using normalized variation")
                        }
                        return child
                    }
                }
            }
        }
        
        return nil
    }
    
    private func findMenuItem(in parentItem: AXUIElement, withTitle title: String) -> AXUIElement? {
        // First try to get menu using AXMenu attribute
        var menuRef: CFTypeRef?
        let menuResult = AXUIElementCopyAttributeValue(parentItem, kAXMenuAttribute as CFString, &menuRef)
        
        if verbose {
            print("    Looking for submenu of parent using AXMenu, result: \(menuResult == .success ? "success" : "failed")")
        }
        
        var children: [AXUIElement]? = nil
        
        if menuResult == .success, let menu = menuRef {
            // Try to get children from the menu
            var childrenRef: CFTypeRef?
            let childrenResult = AXUIElementCopyAttributeValue(menu as! AXUIElement, kAXChildrenAttribute as CFString, &childrenRef)
            
            if verbose {
                print("    Getting children from menu, result: \(childrenResult == .success ? "success" : "failed")")
            }
            
            if childrenResult == .success, let childArray = childrenRef as? [AXUIElement] {
                children = childArray
            }
        }
        
        // If AXMenu didn't work, try getting children directly from the parent
        if children == nil {
            if verbose {
                print("    AXMenu failed, trying to get children directly from parent")
            }
            
            var childrenRef: CFTypeRef?
            let childrenResult = AXUIElementCopyAttributeValue(parentItem, kAXChildrenAttribute as CFString, &childrenRef)
            
            if verbose {
                print("    Getting children directly, result: \(childrenResult == .success ? "success" : "failed")")
            }
            
            if childrenResult == .success, let childArray = childrenRef as? [AXUIElement] {
                // Check if the child is itself a menu
                if childArray.count == 1 {
                    var roleRef: CFTypeRef?
                    let roleResult = AXUIElementCopyAttributeValue(childArray[0], kAXRoleAttribute as CFString, &roleRef)
                    if roleResult == .success, let role = roleRef as? String, role == "AXMenu" {
                        if verbose {
                            print("    Found AXMenu as child, getting its children")
                        }
                        // Get children of the menu
                        var menuChildrenRef: CFTypeRef?
                        let menuChildrenResult = AXUIElementCopyAttributeValue(childArray[0], kAXChildrenAttribute as CFString, &menuChildrenRef)
                        if menuChildrenResult == .success, let menuChildren = menuChildrenRef as? [AXUIElement] {
                            children = menuChildren
                        }
                    } else {
                        children = childArray
                    }
                } else {
                    children = childArray
                }
            }
        }
        
        guard let menuChildren = children else {
            if verbose {
                print("    No children found")
            }
            return nil
        }
        
        if verbose {
            print("    Found \(menuChildren.count) children")
        }
        
        // Get all possible variations of the title
        let titleVariations = normalizeMenuTitle(title)
        
        for child in menuChildren {
            if let itemTitle = getTitle(of: child) {
                if verbose {
                    print("      - \(itemTitle)")
                }
                // Check if item title matches any variation
                for variation in titleVariations {
                    if itemTitle == variation {
                        if verbose && variation != title {
                            print("      Matched using normalized variation: '\(variation)'")
                        }
                        return child
                    }
                }
            } else {
                if verbose {
                    // Try to get role to understand what type of element this is
                    var roleRef: CFTypeRef?
                    let roleResult = AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef)
                    if roleResult == .success, let role = roleRef as? String {
                        print("      - (untitled element with role: \(role))")
                    } else {
                        print("      - (untitled element)")
                    }
                }
            }
        }
        
        return nil
    }
    
    // Find menu item with force-opening the parent menu
    private func findMenuItemWithForceOpen(in parentItem: AXUIElement, withTitle title: String) -> AXUIElement? {
        // First try without opening
        if let item = findMenuItem(in: parentItem, withTitle: title) {
            return item
        }
        
        // If not found, try opening the parent menu first
        _ = performClick(on: parentItem)
        Thread.sleep(forTimeInterval: menuOpenDelay)
        
        // Now try again
        return findMenuItem(in: parentItem, withTitle: title)
    }
    
    // Find menu item without opening parent menu
    private func findMenuItemWithoutOpening(in parentItem: AXUIElement, withTitle title: String) -> AXUIElement? {
        // Only try to find without opening - no clicks
        return findMenuItem(in: parentItem, withTitle: title)
    }
    
    // Send escape key to close menu
    private func sendEscapeKey() {
        if let event = CGEvent(keyboardEventSource: nil, virtualKey: 0x35, keyDown: true) {
            event.post(tap: .cghidEventTap)
        }
        if let event = CGEvent(keyboardEventSource: nil, virtualKey: 0x35, keyDown: false) {
            event.post(tap: .cghidEventTap)
        }
        Thread.sleep(forTimeInterval: escapeKeyDelay)
    }
    
    // Normalize menu title to handle typography variations
    private func normalizeMenuTitle(_ title: String) -> [String] {
        var variations: [String] = [title]
        
        // Convert three dots to ellipsis
        if title.contains("...") {
            let withEllipsis = title.replacingOccurrences(of: "...", with: "…")
            variations.append(withEllipsis)
        }
        
        // Convert ellipsis to three dots (reverse case)
        if title.contains("…") {
            let withDots = title.replacingOccurrences(of: "…", with: "...")
            variations.append(withDots)
        }
        
        // Handle smart quotes
        if title.contains("'") || title.contains("'") {
            let normalized = title
                .replacingOccurrences(of: "'", with: "'")
                .replacingOccurrences(of: "'", with: "'")
            if normalized != title {
                variations.append(normalized)
            }
        }
        
        if title.contains("\u{201C}") || title.contains("\u{201D}") {
            let normalized = title
                .replacingOccurrences(of: "\u{201C}", with: "\"")
                .replacingOccurrences(of: "\u{201D}", with: "\"")
            if normalized != title {
                variations.append(normalized)
            }
        }
        
        // Handle dashes
        if title.contains("—") { // em dash
            let normalized = title.replacingOccurrences(of: "—", with: "-")
            variations.append(normalized)
        }
        
        if title.contains("–") { // en dash
            let normalized = title.replacingOccurrences(of: "–", with: "-")
            variations.append(normalized)
        }
        
        return variations.removingDuplicates()
    }
    
    // MARK: - Execution Methods
    
    // Try multiple execution methods with fallback
    private func executeMenuItem(_ element: AXUIElement, methods: [ExecutionMethod]) -> Bool {
        for method in methods {
            if verbose {
                print("  → Trying method: \(method.rawValue)")
            }
            
            let success: Bool
            switch method {
            case .pick:
                success = performDirectPick(on: element)
            case .showAndPick:
                success = performShowAndPick(on: element)
            case .keyboard:
                success = performKeyboardShortcut(on: element)
            case .selector:
                success = performSelectorAction(on: element)
            case .click:
                success = performClick(on: element)
            }
            
            if success {
                if verbose {
                    print("  ✓ Method \(method.rawValue) succeeded")
                }
                return true
            } else if verbose {
                print("  ✗ Method \(method.rawValue) failed")
            }
        }
        
        return false
    }
    
    // Method 1: Direct Pick Action (Raycast-style)
    private func performDirectPick(on element: AXUIElement) -> Bool {
        let result = AXUIElementPerformAction(element, "AXPick" as CFString)
        return result == .success
    }
    
    // Method 2: Show Menu then Pick
    private func performShowAndPick(on element: AXUIElement) -> Bool {
        // First try to show the menu without visual display
        var showResult = AXUIElementPerformAction(element, "AXShowMenu" as CFString)
        if showResult != .success {
            // Try alternate show action
            showResult = AXUIElementPerformAction(element, "AXShowAlternateUI" as CFString)
        }
        
        if showResult == .success {
            // Now try to pick the item
            let pickResult = AXUIElementPerformAction(element, "AXPick" as CFString)
            return pickResult == .success
        }
        
        return false
    }
    
    // Method 3: Extract and simulate keyboard shortcut
    private func performKeyboardShortcut(on element: AXUIElement) -> Bool {
        // Use KeyboardHelper to extract and simulate shortcut
        guard let shortcut = keyboardHelper.extractKeyboardShortcut(from: element) else {
            if verbose {
                print("    No keyboard shortcut found")
            }
            return false
        }
        
        if verbose {
            print("    Found shortcut: \(shortcut.description)")
        }
        
        return keyboardHelper.simulateKeyboardShortcut(shortcut)
    }
    
    // Method 4: NSMenuItem selector invocation
    private func performSelectorAction(on element: AXUIElement) -> Bool {
        // Use NSMenuBridge to execute menu item action
        let success = nsMenuBridge.executeMenuItemAction(from: element, appName: currentAppName)
        
        if verbose && success {
            print("    NSMenuItem action executed successfully")
        } else if verbose {
            print("    NSMenuItem action failed or not available")
        }
        
        return success
    }
    
    // Method 5: Traditional click (fallback) - made public for StateAwareMenuHelper
    func performClick(on element: AXUIElement) -> Bool {
        let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
        return result == .success
    }
    
    // Access to keyboard helper for external use
    func getKeyboardHelper() -> KeyboardHelper {
        return keyboardHelper
    }
    
    // Access to NSMenu bridge for external use
    func getNSMenuBridge() -> NSMenuBridge {
        return nsMenuBridge
    }
    
    // Access to AppleScript bridge for external use
    func getAppleScriptBridge() -> AppleScriptBridge? {
        if appleScriptBridge == nil {
            appleScriptBridge = AppleScriptBridge()
            // Configure with optimized delays
            appleScriptBridge?.menuOpenDelay = menuOpenDelay
            appleScriptBridge?.useCaching = true
        }
        return appleScriptBridge
    }
    
    // Check all required permissions
    func checkAllPermissions() -> (accessibility: Bool, keyboard: Bool) {
        return (
            accessibility: checkAccessibilityPermissions(),
            keyboard: keyboardHelper.checkKeyboardPermissions()
        )
    }
}

// Extension to remove duplicates from array
extension Array where Element: Hashable {
    func removingDuplicates() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}