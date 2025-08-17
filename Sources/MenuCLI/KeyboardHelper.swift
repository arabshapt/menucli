import Foundation
import ApplicationServices
import Carbon

// Helper class for keyboard shortcut extraction and simulation
class KeyboardHelper {
    
    // Struct to represent a keyboard shortcut
    struct KeyboardShortcut {
        let character: String
        let modifiers: CGEventFlags
        let keyCode: CGKeyCode
        
        var description: String {
            var parts: [String] = []
            
            if modifiers.contains(.maskCommand) { parts.append("⌘") }
            if modifiers.contains(.maskShift) { parts.append("⇧") }
            if modifiers.contains(.maskAlternate) { parts.append("⌥") }
            if modifiers.contains(.maskControl) { parts.append("⌃") }
            
            parts.append(character.uppercased())
            return parts.joined()
        }
    }
    
    // Extract keyboard shortcut from AXUIElement menu item
    func extractKeyboardShortcut(from element: AXUIElement) -> KeyboardShortcut? {
        // Try to get the keyboard shortcut character
        var cmdCharRef: CFTypeRef?
        let cmdCharResult = AXUIElementCopyAttributeValue(element, "AXMenuItemCmdChar" as CFString, &cmdCharRef)
        
        guard cmdCharResult == .success, 
              let cmdChar = cmdCharRef as? String,
              !cmdChar.isEmpty else {
            return nil
        }
        
        // Get modifier flags
        var modifiersRef: CFTypeRef?
        let modifiersResult = AXUIElementCopyAttributeValue(element, "AXMenuItemCmdModifiers" as CFString, &modifiersRef)
        
        var modifiers: CGEventFlags = []
        if modifiersResult == .success, let modifiersNum = modifiersRef as? NSNumber {
            modifiers = parseModifierFlags(from: modifiersNum.intValue)
        } else {
            // Default to Command if no modifiers specified but shortcut exists
            modifiers = .maskCommand
        }
        
        // Convert character to key code
        guard let keyCode = characterToKeyCode(cmdChar) else {
            return nil
        }
        
        return KeyboardShortcut(character: cmdChar, modifiers: modifiers, keyCode: keyCode)
    }
    
    // Simulate keyboard shortcut
    func simulateKeyboardShortcut(_ shortcut: KeyboardShortcut) -> Bool {
        // Create key down event
        guard let keyDownEvent = CGEvent(keyboardEventSource: nil, 
                                       virtualKey: shortcut.keyCode, 
                                       keyDown: true) else {
            return false
        }
        
        // Create key up event  
        guard let keyUpEvent = CGEvent(keyboardEventSource: nil,
                                     virtualKey: shortcut.keyCode,
                                     keyDown: false) else {
            return false
        }
        
        // Set modifier flags
        keyDownEvent.flags = shortcut.modifiers
        keyUpEvent.flags = shortcut.modifiers
        
        // Post the events
        keyDownEvent.post(tap: .cghidEventTap)
        
        // Small delay between key down and up
        usleep(10000) // 10ms
        
        keyUpEvent.post(tap: .cghidEventTap)
        
        return true
    }
    
    // Simulate keyboard shortcut from string (e.g. "cmd+s", "cmd+shift+n")
    func simulateKeyboardShortcut(from shortcutString: String) -> Bool {
        guard let shortcut = parseShortcutString(shortcutString) else {
            return false
        }
        
        return simulateKeyboardShortcut(shortcut)
    }
    
    // MARK: - Private Helper Methods
    
    // Parse modifier flags from integer
    private func parseModifierFlags(from value: Int) -> CGEventFlags {
        var flags: CGEventFlags = []
        
        // Bit flags from NSEvent.ModifierFlags
        if value & (1 << 0) != 0 { flags.insert(.maskCommand) }   // Command
        if value & (1 << 1) != 0 { flags.insert(.maskShift) }     // Shift  
        if value & (1 << 2) != 0 { flags.insert(.maskAlternate) } // Option
        if value & (1 << 3) != 0 { flags.insert(.maskControl) }   // Control
        
        return flags
    }
    
    // Parse shortcut string like "cmd+s" or "cmd+shift+n"
    private func parseShortcutString(_ shortcutString: String) -> KeyboardShortcut? {
        let components = shortcutString.lowercased().components(separatedBy: "+")
        
        guard !components.isEmpty else { return nil }
        
        var modifiers: CGEventFlags = []
        var character = ""
        
        for component in components {
            switch component.trimmingCharacters(in: .whitespaces) {
            case "cmd", "command":
                modifiers.insert(.maskCommand)
            case "shift":
                modifiers.insert(.maskShift)
            case "alt", "option":
                modifiers.insert(.maskAlternate)
            case "ctrl", "control":
                modifiers.insert(.maskControl)
            default:
                character = component.trimmingCharacters(in: .whitespaces)
            }
        }
        
        guard !character.isEmpty,
              let keyCode = characterToKeyCode(character) else {
            return nil
        }
        
        return KeyboardShortcut(character: character, modifiers: modifiers, keyCode: keyCode)
    }
    
    // Convert character to CGKeyCode
    private func characterToKeyCode(_ character: String) -> CGKeyCode? {
        let char = character.lowercased()
        
        // Common character mappings
        let characterMap: [String: CGKeyCode] = [
            "a": 0, "b": 11, "c": 8, "d": 2, "e": 14, "f": 3, "g": 5, "h": 4, "i": 34,
            "j": 38, "k": 40, "l": 37, "m": 46, "n": 45, "o": 31, "p": 35, "q": 12,
            "r": 15, "s": 1, "t": 17, "u": 32, "v": 9, "w": 13, "x": 7, "y": 16, "z": 6,
            "0": 29, "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26,
            "8": 28, "9": 25,
            " ": 49, "space": 49, "return": 36, "enter": 36, "tab": 48, "escape": 53,
            "delete": 51, "backspace": 51,
            "f1": 122, "f2": 120, "f3": 99, "f4": 118, "f5": 96, "f6": 97, "f7": 98,
            "f8": 100, "f9": 101, "f10": 109, "f11": 103, "f12": 111,
            "left": 123, "right": 124, "down": 125, "up": 126,
            ",": 43, ".": 47, ";": 41, "'": 39, "[": 33, "]": 30, "\\": 42,
            "-": 27, "=": 24, "`": 50, "/": 44
        ]
        
        return characterMap[char]
    }
    
    // Get key code for special keys
    private func specialKeyToKeyCode(_ key: String) -> CGKeyCode? {
        let specialKeys: [String: CGKeyCode] = [
            "pageup": 116,
            "pagedown": 121,
            "home": 115,
            "end": 119,
            "insert": 114,
            "help": 114,
            "forwarddelete": 117,
            "clear": 71,
            "numlock": 71
        ]
        
        return specialKeys[key.lowercased()]
    }
    
    // Check if we have permission to simulate keyboard events
    func checkKeyboardPermissions() -> Bool {
        // Try to create a test event
        let testEvent = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false)
        return testEvent != nil
    }
    
    // Get human-readable description of required permissions
    func getPermissionInstructions() -> String {
        return """
        This application needs permission to simulate keyboard events.
        
        To grant permission:
        1. Open System Preferences > Security & Privacy > Privacy
        2. Select "Accessibility" from the left panel
        3. Add this application to the list and check the box
        
        Alternatively, you can use System Preferences > Privacy & Security > Input Monitoring
        """
    }
}

// Extension for common keyboard shortcuts
extension KeyboardHelper {
    
    // Common application shortcuts
    static let commonShortcuts: [String: String] = [
        "copy": "cmd+c",
        "paste": "cmd+v", 
        "cut": "cmd+x",
        "undo": "cmd+z",
        "redo": "cmd+shift+z",
        "save": "cmd+s",
        "open": "cmd+o",
        "new": "cmd+n",
        "close": "cmd+w",
        "quit": "cmd+q",
        "find": "cmd+f",
        "replace": "cmd+alt+f",
        "selectall": "cmd+a",
        "print": "cmd+p",
        "preferences": "cmd+,",
        "minimize": "cmd+m",
        "hide": "cmd+h",
        "fullscreen": "cmd+ctrl+f"
    ]
    
    // Simulate common shortcut by name
    func simulateCommonShortcut(_ name: String) -> Bool {
        guard let shortcutString = KeyboardHelper.commonShortcuts[name.lowercased()] else {
            return false
        }
        
        return simulateKeyboardShortcut(from: shortcutString)
    }
}