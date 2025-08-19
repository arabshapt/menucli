import Foundation
import ApplicationServices

// Extended menu helper with state awareness and conditional operations
class StateAwareMenuHelper {
    private let menuHelper: MenuHelper
    private let appleScriptBridge: AppleScriptBridge
    
    init(menuHelper: MenuHelper) {
        self.menuHelper = menuHelper
        self.appleScriptBridge = menuHelper.getAppleScriptBridge() ?? AppleScriptBridge()
    }
    
    // Get the state of a menu item
    func getMenuItemState(app: AXUIElement, menuPath: [String]) -> MenuItemState {
        // Try to find the menu item
        guard let menuItem = menuHelper.findMenuItem(app: app, menuPath: menuPath) else {
            return MenuItemState(
                exists: false,
                enabled: false,
                checked: false,
                title: nil,
                hasSubmenu: false,
                keyboardShortcut: nil
            )
        }
        
        let title = menuHelper.getTitle(of: menuItem)
        let enabled = menuHelper.isMenuItemEnabled(menuItem)
        let checked = isMenuItemChecked(menuItem)
        let hasSubmenu = menuHelper.hasSubmenu(menuItem)
        let shortcut = getKeyboardShortcut(menuItem)
        
        return MenuItemState(
            exists: true,
            enabled: enabled,
            checked: checked,
            title: title,
            hasSubmenu: hasSubmenu,
            keyboardShortcut: shortcut
        )
    }
    
    // Check if menu item is checked
    func isMenuItemChecked(_ element: AXUIElement) -> Bool {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, "AXMenuItemMarkChar" as CFString, &value)
        
        if result == .success, let markChar = value as? String {
            // Check for checkmark character (✓)
            return !markChar.isEmpty
        }
        
        return false
    }
    
    // Get keyboard shortcut for menu item
    func getKeyboardShortcut(_ element: AXUIElement) -> String? {
        var cmdChar: CFTypeRef?
        var modifiers: CFTypeRef?
        
        let cmdResult = AXUIElementCopyAttributeValue(element, "AXMenuItemCmdChar" as CFString, &cmdChar)
        let modResult = AXUIElementCopyAttributeValue(element, "AXMenuItemCmdModifiers" as CFString, &modifiers)
        
        if cmdResult == .success, let char = cmdChar as? String {
            var shortcut = ""
            
            if modResult == .success, let modifierFlags = modifiers as? Int {
                if modifierFlags & (1 << 0) != 0 { shortcut += "⇧" } // Shift
                if modifierFlags & (1 << 1) != 0 { shortcut += "⌃" } // Control
                if modifierFlags & (1 << 2) != 0 { shortcut += "⌥" } // Option
                if modifierFlags & (1 << 3) != 0 { shortcut += "⌘" } // Command
            }
            
            shortcut += char.uppercased()
            return shortcut.isEmpty ? nil : shortcut
        }
        
        return nil
    }
    
    // Click menu item only if it's enabled
    func clickIfEnabled(app: AXUIElement, menuPath: [String]) -> Bool {
        let state = getMenuItemState(app: app, menuPath: menuPath)
        
        if state.exists && state.enabled {
            return menuHelper.clickMenuItem(app: app, menuPath: menuPath)
        }
        
        return false
    }
    
    // Wait for menu item to become enabled
    func waitForEnabled(
        app: AXUIElement,
        menuPath: [String],
        timeout: TimeInterval = 5.0,
        checkInterval: TimeInterval = 0.1
    ) -> Bool {
        let startTime = Date()
        
        while Date().timeIntervalSince(startTime) < timeout {
            let state = getMenuItemState(app: app, menuPath: menuPath)
            
            if state.exists && state.enabled {
                return true
            }
            
            Thread.sleep(forTimeInterval: checkInterval)
        }
        
        return false
    }
    
    // Smart toggle operation
    func toggle(app: AXUIElement, menuPath: [String]) -> Bool {
        // Get current menu item
        guard let lastComponent = menuPath.last else { return false }
        
        // Check if this is a toggle menu item
        let (isToggle, _) = MenuItemAlternatives.detectToggleState(menuItemTitle: lastComponent)
        
        if isToggle {
            // Try current state first
            if menuHelper.menuItemExists(app: app, menuPath: menuPath) {
                return menuHelper.clickMenuItem(app: app, menuPath: menuPath)
            }
            
            // Try alternative state
            if let alternativeTitle = MenuItemAlternatives.getToggleAlternative(for: lastComponent) {
                var alternativePath = menuPath
                alternativePath[alternativePath.count - 1] = alternativeTitle
                
                if menuHelper.menuItemExists(app: app, menuPath: alternativePath) {
                    return menuHelper.clickMenuItem(app: app, menuPath: alternativePath)
                }
            }
        }
        
        // Not a toggle, just click it
        return menuHelper.clickMenuItem(app: app, menuPath: menuPath)
    }
    
    // Click with alternatives and fallbacks
    func clickWithAlternatives(
        app: AXUIElement,
        menuPath: String,
        verbose: Bool = false
    ) -> Bool {
        let (workingPath, found) = MenuItemAlternatives.findWorkingMenuItem(
            app: app,
            menuPath: menuPath,
            using: menuHelper
        )
        
        if found {
            if verbose {
                print("✓ Found working menu item: \(workingPath.joined(separator: " > "))")
            }
            return menuHelper.clickMenuItem(app: app, menuPath: workingPath)
        }
        
        if verbose {
            print("✗ No working alternative found for: \(menuPath)")
        }
        
        return false
    }
    
    // Click menu items matching a pattern
    func clickPattern(
        app: AXUIElement,
        menuPath: [String],
        verbose: Bool = false
    ) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        // Navigate to the parent menu if needed
        var currentElement: AXUIElement? = nil
        
        if menuPath.count > 1 {
            // Navigate to parent menu
            let parentPath = Array(menuPath.dropLast())
            currentElement = menuHelper.findMenuItem(app: app, menuPath: parentPath)
            
            if currentElement == nil {
                if verbose {
                    print("✗ Parent menu not found: \(parentPath.joined(separator: " > "))")
                }
                return false
            }
        }
        
        // Get menu items to search
        let menuItems: [AXUIElement]
        if let parent = currentElement {
            menuItems = menuHelper.getSubmenuItems(of: parent)
        } else {
            // Top-level menu bar
            guard let menuBar = menuHelper.getMenuBar(for: app) else { return false }
            menuItems = menuHelper.getMenuBarItems(of: menuBar)
        }
        
        // Find matching items
        let pattern = menuPath.last!
        let matches = PatternMatcher.findMatchingMenuItems(
            in: menuItems,
            pattern: pattern,
            using: menuHelper
        )
        
        if matches.isEmpty {
            if verbose {
                print("✗ No menu items match pattern: \(pattern)")
            }
            return false
        }
        
        if matches.count > 1 && verbose {
            print("⚠️ Multiple matches found for pattern: \(pattern)")
            for match in matches {
                if let title = menuHelper.getTitle(of: match) {
                    print("  - \(title)")
                }
            }
            print("  Clicking first match...")
        }
        
        // Click the first match
        return menuHelper.performClick(on: matches[0])
    }
    
    // Batch operation with state checking
    func batchClickWithStateCheck(
        app: AXUIElement,
        menuPaths: [[String]],
        skipDisabled: Bool = true,
        verbose: Bool = false
    ) -> [Bool] {
        var results: [Bool] = []
        
        for path in menuPaths {
            let pathStr = path.joined(separator: " > ")
            
            if skipDisabled {
                let state = getMenuItemState(app: app, menuPath: path)
                
                if !state.exists {
                    if verbose {
                        print("⚠️ Skipping (not found): \(pathStr)")
                    }
                    results.append(false)
                    continue
                }
                
                if !state.enabled {
                    if verbose {
                        print("⚠️ Skipping (disabled): \(pathStr)")
                    }
                    results.append(false)
                    continue
                }
            }
            
            let success = menuHelper.clickMenuItem(app: app, menuPath: path)
            results.append(success)
            
            if verbose {
                print(success ? "✅ \(pathStr)" : "❌ \(pathStr)")
            }
        }
        
        return results
    }
    
    // Retry with exponential backoff
    func clickWithRetry(
        app: AXUIElement,
        menuPath: [String],
        maxRetries: Int = 3,
        initialDelay: TimeInterval = 0.1
    ) -> Bool {
        var delay = initialDelay
        
        for attempt in 0..<maxRetries {
            if attempt > 0 {
                Thread.sleep(forTimeInterval: delay)
                delay *= 2 // Exponential backoff
            }
            
            if menuHelper.clickMenuItem(app: app, menuPath: menuPath) {
                return true
            }
        }
        
        return false
    }
}