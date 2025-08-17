import Foundation
import AppKit
import ApplicationServices

// Bridge to NSMenuItem for direct selector invocation
class NSMenuBridge {
    
    // Result of menu item action resolution
    struct MenuItemAction {
        let selector: Selector?
        let target: Any?
        let representedObject: Any?
        let enabled: Bool
        
        var isValid: Bool {
            return selector != nil && target != nil && enabled
        }
    }
    
    // Cache for menu item actions to improve performance
    private var actionCache: [String: MenuItemAction] = [:]
    private let cacheTimeout: TimeInterval = 30.0 // 30 seconds
    private var cacheTimestamps: [String: Date] = [:]
    
    // Execute menu item using NSMenuItem selector invocation
    func executeMenuItemAction(from axElement: AXUIElement, appName: String) -> Bool {
        // Try to get the menu item action info
        guard let action = getMenuItemAction(from: axElement, appName: appName) else {
            return false
        }
        
        // Validate that the action is executable
        guard action.isValid else {
            return false
        }
        
        // Execute the action
        return performAction(action)
    }
    
    // Get menu item action information
    func getMenuItemAction(from axElement: AXUIElement, appName: String) -> MenuItemAction? {
        // Create cache key from AX element and app name
        let cacheKey = createCacheKey(for: axElement, appName: appName)
        
        // Check cache first
        if let cached = getCachedAction(for: cacheKey) {
            return cached
        }
        
        // Try multiple approaches to get NSMenuItem
        var action: MenuItemAction?
        
        // Method 1: Try to get NSMenuItem directly from AXUIElement
        action = getActionFromAXElement(axElement)
        
        // Method 2: Try to resolve through application's menu structure
        if action == nil {
            action = getActionFromAppMenus(axElement: axElement, appName: appName)
        }
        
        // Method 3: Try to get action through responder chain
        if action == nil {
            action = getActionFromResponderChain(axElement: axElement, appName: appName)
        }
        
        // Cache the result
        if let action = action {
            cacheAction(action, for: cacheKey)
        }
        
        return action
    }
    
    // MARK: - Private Methods
    
    // Method 1: Extract action directly from AXUIElement
    private func getActionFromAXElement(_ axElement: AXUIElement) -> MenuItemAction? {
        // Try to get the underlying NSMenuItem
        // Note: This approach works for some applications that expose NSMenuItem
        
        var titleRef: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(axElement, kAXTitleAttribute as CFString, &titleRef)
        
        guard titleResult == .success, let title = titleRef as? String else {
            return nil
        }
        
        // Try to get action selector string
        var actionRef: CFTypeRef?
        let actionResult = AXUIElementCopyAttributeValue(axElement, "AXMenuItemCmdAction" as CFString, &actionRef)
        
        if actionResult == .success, let actionString = actionRef as? String {
            let selector = NSSelectorFromString(actionString)
            
            // Try to find the target (usually NSApp or first responder)
            let target = NSApp.target(forAction: selector)
            
            // Check if enabled
            var enabledRef: CFTypeRef?
            let enabledResult = AXUIElementCopyAttributeValue(axElement, kAXEnabledAttribute as CFString, &enabledRef)
            let enabled = (enabledResult == .success && (enabledRef as? NSNumber)?.boolValue == true) || enabledResult != .success
            
            return MenuItemAction(
                selector: selector,
                target: target,
                representedObject: title,
                enabled: enabled
            )
        }
        
        return nil
    }
    
    // Method 2: Find action through application's menu structure
    private func getActionFromAppMenus(axElement: AXUIElement, appName: String) -> MenuItemAction? {
        // Check if the target application is running
        guard NSWorkspace.shared.runningApplications.contains(where: { 
            $0.localizedName == appName 
        }) else {
            return nil
        }
        
        // Get menu title for matching
        var titleRef: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(axElement, kAXTitleAttribute as CFString, &titleRef)
        
        guard titleResult == .success, let targetTitle = titleRef as? String else {
            return nil
        }
        
        // Try to find matching NSMenuItem in the app's menu
        if let mainMenu = NSApp.mainMenu {
            return findMenuItemInMenu(mainMenu, withTitle: targetTitle)
        }
        
        return nil
    }
    
    // Method 3: Try to resolve through responder chain
    private func getActionFromResponderChain(axElement: AXUIElement, appName: String) -> MenuItemAction? {
        // Get menu item title
        var titleRef: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(axElement, kAXTitleAttribute as CFString, &titleRef)
        
        guard titleResult == .success, let title = titleRef as? String else {
            return nil
        }
        
        // Try common selectors based on menu item title
        let commonActions = getCommonActions(for: title)
        
        for selector in commonActions {
            if let target = NSApp.target(forAction: selector) {
                return MenuItemAction(
                    selector: selector,
                    target: target,
                    representedObject: title,
                    enabled: true
                )
            }
        }
        
        return nil
    }
    
    // Recursively search menu for matching item
    private func findMenuItemInMenu(_ menu: NSMenu, withTitle targetTitle: String) -> MenuItemAction? {
        for item in menu.items {
            if item.title == targetTitle {
                return MenuItemAction(
                    selector: item.action,
                    target: item.target,
                    representedObject: item.representedObject,
                    enabled: item.isEnabled
                )
            }
            
            // Check submenu
            if let submenu = item.submenu {
                if let found = findMenuItemInMenu(submenu, withTitle: targetTitle) {
                    return found
                }
            }
        }
        
        return nil
    }
    
    // Get common selectors for menu titles
    private func getCommonActions(for title: String) -> [Selector] {
        let titleLower = title.lowercased()
        var selectors: [Selector] = []
        
        // Common menu item mappings
        let actionMap: [String: [String]] = [
            "copy": ["copy:", "copySelection:"],
            "paste": ["paste:", "pasteAsPlainText:"],
            "cut": ["cut:", "cutSelection:"],
            "undo": ["undo:", "undoLastAction:"],
            "redo": ["redo:", "redoLastAction:"],
            "save": ["save:", "saveDocument:", "saveDocumentAs:"],
            "open": ["open:", "openDocument:"],
            "new": ["new:", "newDocument:", "newWindow:"],
            "close": ["close:", "closeWindow:", "closeDocument:"],
            "quit": ["quit:", "terminate:"],
            "find": ["find:", "showFindPanel:"],
            "replace": ["replace:", "showReplacePanel:"],
            "select all": ["selectAll:", "selectAllItems:"],
            "preferences": ["preferences:", "showPreferences:", "showPreferencesWindow:"],
            "about": ["about:", "showAbout:", "orderFrontStandardAboutPanel:"],
            "help": ["help:", "showHelp:", "showHelpMenu:"],
            "minimize": ["minimize:", "miniaturize:"],
            "zoom": ["zoom:", "performZoom:"],
            "hide": ["hide:", "hideApplication:"],
            "show all": ["unhideAllApplications:"],
            "print": ["print:", "printDocument:"],
            "page setup": ["pageSetup:", "runPageLayout:"]
        ]
        
        // Look for matching actions
        for (key, actions) in actionMap {
            if titleLower.contains(key) || key.contains(titleLower) {
                selectors.append(contentsOf: actions.map { NSSelectorFromString($0) })
            }
        }
        
        // If no specific mapping found, try generic selectors
        if selectors.isEmpty {
            // Create selector from title (replace spaces with nothing, make camelCase)
            let cleanTitle = title.replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: "...", with: "")
            let selectorName = cleanTitle.prefix(1).lowercased() + cleanTitle.dropFirst() + ":"
            selectors.append(NSSelectorFromString(selectorName))
        }
        
        return selectors
    }
    
    // Execute the resolved action
    private func performAction(_ action: MenuItemAction) -> Bool {
        guard let selector = action.selector,
              let target = action.target else {
            return false
        }
        
        // Check if target responds to selector (cast to AnyObject for responds check)
        if let objectTarget = target as? AnyObject {
            guard objectTarget.responds(to: selector) else {
                return false
            }
        }
        
        // Send the action
        let result = NSApp.sendAction(selector, to: target, from: action.representedObject)
        return result
    }
    
    // MARK: - Caching
    
    private func createCacheKey(for axElement: AXUIElement, appName: String) -> String {
        // Create a unique key based on element properties
        var titleRef: CFTypeRef?
        let titleResult = AXUIElementCopyAttributeValue(axElement, kAXTitleAttribute as CFString, &titleRef)
        let title = (titleResult == .success) ? (titleRef as? String ?? "") : ""
        
        var roleRef: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(axElement, kAXRoleAttribute as CFString, &roleRef)
        let role = (roleResult == .success) ? (roleRef as? String ?? "") : ""
        
        return "\(appName):\(role):\(title)"
    }
    
    private func getCachedAction(for key: String) -> MenuItemAction? {
        guard let timestamp = cacheTimestamps[key],
              Date().timeIntervalSince(timestamp) < cacheTimeout else {
            // Cache expired
            actionCache.removeValue(forKey: key)
            cacheTimestamps.removeValue(forKey: key)
            return nil
        }
        
        return actionCache[key]
    }
    
    private func cacheAction(_ action: MenuItemAction, for key: String) {
        actionCache[key] = action
        cacheTimestamps[key] = Date()
    }
    
    // Clear expired cache entries
    func cleanupCache() {
        let now = Date()
        let expiredKeys = cacheTimestamps.compactMap { key, timestamp in
            now.timeIntervalSince(timestamp) >= cacheTimeout ? key : nil
        }
        
        for key in expiredKeys {
            actionCache.removeValue(forKey: key)
            cacheTimestamps.removeValue(forKey: key)
        }
    }
    
    // Get cache statistics
    func getCacheStats() -> (entries: Int, hitRate: Double) {
        return (entries: actionCache.count, hitRate: 0.0) // TODO: Implement hit rate tracking
    }
}