import Foundation
import ApplicationServices

// Handles alternative menu item names and resolution
class MenuItemAlternatives {
    
    // Parse menu path with alternatives (using | separator)
    static func parseAlternatives(from path: String) -> [[String]] {
        let components = path.components(separatedBy: " > ")
        var alternatives: [[String]] = []
        
        for component in components {
            if component.contains("|") {
                // This component has alternatives
                let options = component.split(separator: "|").map { 
                    $0.trimmingCharacters(in: .whitespaces) 
                }
                alternatives.append(options)
            } else {
                // Single option
                alternatives.append([component])
            }
        }
        
        return alternatives
    }
    
    // Generate all possible paths from alternatives
    static func generatePaths(from alternatives: [[String]]) -> [[String]] {
        guard !alternatives.isEmpty else { return [] }
        
        if alternatives.count == 1 {
            return alternatives[0].map { [$0] }
        }
        
        var paths: [[String]] = []
        let firstOptions = alternatives[0]
        let remainingAlternatives = Array(alternatives.dropFirst())
        let remainingPaths = generatePaths(from: remainingAlternatives)
        
        for option in firstOptions {
            for path in remainingPaths {
                paths.append([option] + path)
            }
        }
        
        return paths
    }
    
    // Parse fallback chains (using || separator)
    static func parseFallbackChains(from input: String) -> [String] {
        // Use components(separatedBy:) for compatibility with older macOS versions
        return input.components(separatedBy: "||").map { 
            $0.trimmingCharacters(in: .whitespaces) 
        }
    }
    
    // Try to find a working menu item from alternatives
    static func findWorkingMenuItem(
        app: AXUIElement,
        menuPath: String,
        using helper: MenuHelper
    ) -> (path: [String], found: Bool) {
        // First, check for fallback chains
        let chains = parseFallbackChains(from: menuPath)
        
        for chain in chains {
            // Parse alternatives for this chain
            let alternatives = parseAlternatives(from: chain)
            let possiblePaths = generatePaths(from: alternatives)
            
            // Try each possible path
            for path in possiblePaths {
                if helper.menuItemExists(app: app, menuPath: path) {
                    // Check if the item is enabled
                    if let menuItem = helper.findMenuItem(app: app, menuPath: path),
                       helper.isMenuItemEnabled(menuItem) {
                        return (path, true)
                    }
                }
            }
        }
        
        return ([], false)
    }
    
    // Smart toggle detection
    static func detectToggleState(
        menuItemTitle: String
    ) -> (isToggle: Bool, currentState: ToggleState?) {
        let togglePatterns: [(show: String, hide: String)] = [
            ("Show", "Hide"),
            ("Enable", "Disable"),
            ("Start", "Stop"),
            ("Open", "Close"),
            ("Mute", "Unmute"),
            ("Play", "Pause"),
            ("Connect", "Disconnect"),
            ("Lock", "Unlock"),
            ("Maximize", "Minimize"),
            ("Expand", "Collapse")
        ]
        
        for pattern in togglePatterns {
            if menuItemTitle.contains(pattern.show) {
                return (true, .off)
            } else if menuItemTitle.contains(pattern.hide) {
                return (true, .on)
            }
        }
        
        return (false, nil)
    }
    
    // Get the opposite toggle state menu item name
    static func getToggleAlternative(for menuItemTitle: String) -> String? {
        let toggleMappings: [String: String] = [
            "Show": "Hide",
            "Hide": "Show",
            "Enable": "Disable",
            "Disable": "Enable",
            "Start": "Stop",
            "Stop": "Start",
            "Open": "Close",
            "Close": "Open",
            "Mute": "Unmute",
            "Unmute": "Mute",
            "Play": "Pause",
            "Pause": "Play",
            "Connect": "Disconnect",
            "Disconnect": "Connect",
            "Lock": "Unlock",
            "Unlock": "Lock",
            "Maximize": "Minimize",
            "Minimize": "Maximize",
            "Expand": "Collapse",
            "Collapse": "Expand"
        ]
        
        for (key, value) in toggleMappings {
            if let range = menuItemTitle.range(of: key) {
                var alternativeTitle = menuItemTitle
                alternativeTitle.replaceSubrange(range, with: value)
                return alternativeTitle
            }
        }
        
        return nil
    }
}

// Toggle state enum
enum ToggleState {
    case on
    case off
    case unknown
}

// Menu item state
struct MenuItemState {
    let exists: Bool
    let enabled: Bool
    let checked: Bool
    let title: String?
    let hasSubmenu: Bool
    let keyboardShortcut: String?
    
    var description: String {
        var parts: [String] = []
        
        if !exists {
            return "not found"
        }
        
        if !enabled {
            parts.append("disabled")
        } else {
            parts.append("enabled")
        }
        
        if checked {
            parts.append("checked")
        }
        
        if hasSubmenu {
            parts.append("has submenu")
        }
        
        if let shortcut = keyboardShortcut {
            parts.append("shortcut: \(shortcut)")
        }
        
        return parts.joined(separator: ", ")
    }
}

// Pattern matching for dynamic menu items
class PatternMatcher {
    
    // Check if a menu title matches a pattern
    static func matches(title: String, pattern: String) -> Bool {
        // Handle wildcard patterns
        if pattern.contains("*") {
            let regexPattern = pattern
                .replacingOccurrences(of: ".", with: "\\.")
                .replacingOccurrences(of: "*", with: ".*")
            
            return matchesRegex(title: title, pattern: "^\(regexPattern)$")
        }
        
        // Handle regex patterns (enclosed in /)
        if pattern.hasPrefix("/") && pattern.hasSuffix("/") {
            let regexPattern = String(pattern.dropFirst().dropLast())
            return matchesRegex(title: title, pattern: regexPattern)
        }
        
        // Exact match
        return title == pattern
    }
    
    // Regex matching helper
    private static func matchesRegex(title: String, pattern: String) -> Bool {
        do {
            let regex = try NSRegularExpression(pattern: pattern, options: .caseInsensitive)
            let range = NSRange(location: 0, length: title.utf16.count)
            return regex.firstMatch(in: title, options: [], range: range) != nil
        } catch {
            // Invalid regex, fall back to exact match
            return false
        }
    }
    
    // Find menu items matching a pattern
    static func findMatchingMenuItems(
        in menuItems: [AXUIElement],
        pattern: String,
        using helper: MenuHelper
    ) -> [AXUIElement] {
        var matchingItems: [AXUIElement] = []
        
        for item in menuItems {
            if let title = helper.getTitle(of: item),
               matches(title: title, pattern: pattern) {
                matchingItems.append(item)
            }
        }
        
        return matchingItems
    }
}