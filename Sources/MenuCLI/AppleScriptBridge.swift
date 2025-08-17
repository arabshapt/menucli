import Foundation
import AppKit

// AppleScriptBridge for guaranteed non-visual menu execution
class AppleScriptBridge {
    
    // Execute menu item using AppleScript (non-visual)
    func clickMenuItem(appName: String, menuPath: [String]) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        // Normalize menu path items (convert ... to … for AppleScript)
        let normalizedPath = menuPath.map { item in
            item.replacingOccurrences(of: "...", with: "…")
        }
        
        // Build AppleScript command
        var script = "tell application \"System Events\"\n"
        script += "    tell application process \"\(appName)\"\n"
        script += "        set frontmost to true\n"
        
        // Navigate menu hierarchy
        if normalizedPath.count == 1 {
            // Just a menu bar item
            script += "        click menu bar item \"\(normalizedPath[0])\" of menu bar 1\n"
        } else {
            // Build nested menu path
            var menuHierarchy = "menu bar item \"\(normalizedPath[0])\" of menu bar 1"
            
            for i in 1..<normalizedPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(normalizedPath[0])\" of " + menuHierarchy
                }
                
                if i == normalizedPath.count - 1 {
                    // Last item - click it
                    script += "        click menu item \"\(normalizedPath[i])\" of \(menuHierarchy)\n"
                } else {
                    // Intermediate menu
                    menuHierarchy = "menu item \"\(normalizedPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        script += "    end tell\n"
        script += "end tell"
        
        // Execute the AppleScript
        return executeAppleScript(script)
    }
    
    // Execute AppleScript and return success
    private func executeAppleScript(_ script: String) -> Bool {
        var error: NSDictionary?
        
        if let scriptObject = NSAppleScript(source: script) {
            _ = scriptObject.executeAndReturnError(&error)
            
            if let error = error {
                // Check if it's just a missing value error (which is often ok)
                if let errorMessage = error["NSAppleScriptErrorMessage"] as? String {
                    if !errorMessage.contains("missing value") {
                        // Real error
                        return false
                    }
                }
            }
            
            return true
        }
        
        return false
    }
    
    // Alternative: Use osascript command line tool
    func clickMenuItemViaOsascript(appName: String, menuPath: [String]) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        // Normalize menu path items (convert ... to … for AppleScript)
        let normalizedPath = menuPath.map { item in
            item.replacingOccurrences(of: "...", with: "…")
        }
        
        // Build osascript command
        var scriptParts: [String] = []
        
        scriptParts.append("tell application \"System Events\"")
        scriptParts.append("tell application process \"\(appName)\"")
        scriptParts.append("set frontmost to true")
        
        if normalizedPath.count == 1 {
            scriptParts.append("click menu bar item \"\(normalizedPath[0])\" of menu bar 1")
        } else {
            var menuHierarchy = "menu bar item \"\(normalizedPath[0])\" of menu bar 1"
            
            for i in 1..<normalizedPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(normalizedPath[0])\" of " + menuHierarchy
                }
                
                if i == normalizedPath.count - 1 {
                    scriptParts.append("click menu item \"\(normalizedPath[i])\" of \(menuHierarchy)")
                } else {
                    menuHierarchy = "menu item \"\(normalizedPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        scriptParts.append("end tell")
        scriptParts.append("end tell")
        
        // Execute via osascript
        let script = scriptParts.joined(separator: "\n")
        let task = Process()
        task.launchPath = "/usr/bin/osascript"
        task.arguments = ["-e", script]
        
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = pipe
        
        task.launch()
        task.waitUntilExit()
        return task.terminationStatus == 0
    }
    
    // Check if a menu item exists using AppleScript
    func menuItemExists(appName: String, menuPath: [String]) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        var script = "tell application \"System Events\"\n"
        script += "    tell application process \"\(appName)\"\n"
        
        if menuPath.count == 1 {
            script += "        exists menu bar item \"\(menuPath[0])\" of menu bar 1\n"
        } else {
            var menuHierarchy = "menu bar item \"\(menuPath[0])\" of menu bar 1"
            
            for i in 1..<menuPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(menuPath[0])\" of " + menuHierarchy
                }
                
                if i == menuPath.count - 1 {
                    script += "        exists menu item \"\(menuPath[i])\" of \(menuHierarchy)\n"
                } else {
                    menuHierarchy = "menu item \"\(menuPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        script += "    end tell\n"
        script += "end tell"
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            
            if error == nil {
                // Check the returned value
                return output.booleanValue
            }
        }
        
        return false
    }
    
    // Get keyboard shortcut using AppleScript
    func getKeyboardShortcut(appName: String, menuPath: [String]) -> String? {
        guard !menuPath.isEmpty else { return nil }
        
        var script = "tell application \"System Events\"\n"
        script += "    tell application process \"\(appName)\"\n"
        
        if menuPath.count > 1 {
            var menuHierarchy = "menu bar item \"\(menuPath[0])\" of menu bar 1"
            
            for i in 1..<menuPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(menuPath[0])\" of " + menuHierarchy
                }
                
                if i == menuPath.count - 1 {
                    script += "        get value of attribute \"AXMenuItemCmdChar\" of menu item \"\(menuPath[i])\" of \(menuHierarchy)\n"
                } else {
                    menuHierarchy = "menu item \"\(menuPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        script += "    end tell\n"
        script += "end tell"
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            
            if error == nil {
                return output.stringValue
            }
        }
        
        return nil
    }
}