import Foundation
import AppKit

// AppleScriptBridge for guaranteed non-visual menu execution
class AppleScriptBridge {
    // Cache for compiled scripts to avoid recompilation
    private var scriptCache: [String: NSAppleScript] = [:]
    private let cacheQueue = DispatchQueue(label: "com.menucli.scriptcache", attributes: .concurrent)
    
    // Configuration for performance tuning
    var menuOpenDelay: TimeInterval = 0.05 // Reduced from 0.2-0.3
    var useCaching: Bool = true
    
    // Execute menu item using AppleScript (non-visual)
    func clickMenuItem(appName: String, menuPath: [String]) -> Bool {
        guard !menuPath.isEmpty else { return false }
        
        // Normalize menu path items (convert ... to … for AppleScript)
        let normalizedPath = menuPath.map { item in
            item.replacingOccurrences(of: "...", with: "…")
        }
        
        // Generate cache key
        let cacheKey = "\(appName):\(normalizedPath.joined(separator: ">"))"
        
        // Build script using optimized string building
        let script = buildMenuClickScript(appName: appName, menuPath: normalizedPath)
        
        // Execute with caching if enabled
        if useCaching {
            return executeAppleScriptWithCache(script, cacheKey: cacheKey)
        } else {
            return executeAppleScript(script)
        }
    }
    
    // Optimized script building using string interpolation
    private func buildMenuClickScript(appName: String, menuPath: [String]) -> String {
        var scriptParts = [String]()
        scriptParts.reserveCapacity(10) // Pre-allocate for performance
        
        scriptParts.append("tell application \"System Events\"")
        scriptParts.append("    tell application process \"\(appName)\"")
        scriptParts.append("        set frontmost to true")
        
        if menuPath.count == 1 {
            scriptParts.append("        click menu bar item \"\(menuPath[0])\" of menu bar 1")
        } else {
            var menuHierarchy = "menu bar item \"\(menuPath[0])\" of menu bar 1"
            
            for i in 1..<menuPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(menuPath[0])\" of " + menuHierarchy
                }
                
                if i == menuPath.count - 1 {
                    scriptParts.append("        click menu item \"\(menuPath[i])\" of \(menuHierarchy)")
                } else {
                    menuHierarchy = "menu item \"\(menuPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        scriptParts.append("    end tell")
        scriptParts.append("end tell")
        
        return scriptParts.joined(separator: "\n")
    }
    
    // Execute AppleScript with caching
    private func executeAppleScriptWithCache(_ script: String, cacheKey: String) -> Bool {
        // Try to get cached script
        var cachedScript: NSAppleScript?
        
        cacheQueue.sync {
            cachedScript = scriptCache[cacheKey]
        }
        
        if let scriptObject = cachedScript {
            // Execute cached script
            var error: NSDictionary?
            _ = scriptObject.executeAndReturnError(&error)
            
            if let error = error {
                if let errorMessage = error["NSAppleScriptErrorMessage"] as? String {
                    if !errorMessage.contains("missing value") {
                        // Real error - invalidate cache
                        cacheQueue.async(flags: .barrier) {
                            self.scriptCache.removeValue(forKey: cacheKey)
                        }
                        return false
                    }
                }
            }
            return true
        } else {
            // Compile and cache new script
            if let scriptObject = NSAppleScript(source: script) {
                // Store in cache
                cacheQueue.async(flags: .barrier) {
                    self.scriptCache[cacheKey] = scriptObject
                }
                
                // Execute
                var error: NSDictionary?
                _ = scriptObject.executeAndReturnError(&error)
                
                if let error = error {
                    if let errorMessage = error["NSAppleScriptErrorMessage"] as? String {
                        if !errorMessage.contains("missing value") {
                            return false
                        }
                    }
                }
                return true
            }
        }
        
        return false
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
    
    // MARK: - Async Execution Methods
    
    // Async version of clickMenuItem
    func clickMenuItemAsync(appName: String, menuPath: [String], completion: @escaping (Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result = self.clickMenuItem(appName: appName, menuPath: menuPath)
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }
    
    // MARK: - Batch Operations
    
    // Execute multiple menu operations in a single AppleScript
    func clickMenuItemsBatch(appName: String, menuPaths: [[String]]) -> [Bool] {
        guard !menuPaths.isEmpty else { return [] }
        
        // Build combined script for all operations
        var scriptParts = [String]()
        scriptParts.append("tell application \"System Events\"")
        scriptParts.append("    tell application process \"\(appName)\"")
        scriptParts.append("        set frontmost to true")
        scriptParts.append("        set results to {}")
        
        for (index, menuPath) in menuPaths.enumerated() {
            let normalizedPath = menuPath.map { $0.replacingOccurrences(of: "...", with: "…") }
            
            // Add delay between operations if needed
            if index > 0 && menuOpenDelay > 0 {
                scriptParts.append("        delay \(menuOpenDelay)")
            }
            
            // Add try block for each operation
            scriptParts.append("        try")
            
            if normalizedPath.count == 1 {
                scriptParts.append("            click menu bar item \"\(normalizedPath[0])\" of menu bar 1")
            } else {
                var menuHierarchy = "menu bar item \"\(normalizedPath[0])\" of menu bar 1"
                
                for i in 1..<normalizedPath.count {
                    if i == 1 {
                        menuHierarchy = "menu \"\(normalizedPath[0])\" of " + menuHierarchy
                    }
                    
                    if i == normalizedPath.count - 1 {
                        scriptParts.append("            click menu item \"\(normalizedPath[i])\" of \(menuHierarchy)")
                    } else {
                        menuHierarchy = "menu item \"\(normalizedPath[i])\" of " + menuHierarchy
                    }
                }
            }
            
            scriptParts.append("            set end of results to true")
            scriptParts.append("        on error")
            scriptParts.append("            set end of results to false")
            scriptParts.append("        end try")
        }
        
        scriptParts.append("        return results")
        scriptParts.append("    end tell")
        scriptParts.append("end tell")
        
        let script = scriptParts.joined(separator: "\n")
        
        // Execute batch script
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            
            if error == nil {
                // Parse results from AppleScript list
                var results: [Bool] = []
                let count = output.numberOfItems
                for i in 1...count {
                    if let item = output.atIndex(i) {
                        results.append(item.booleanValue)
                    }
                }
                return results
            }
        }
        
        // Return all false if execution failed
        return Array(repeating: false, count: menuPaths.count)
    }
    
    // Async batch operations
    func clickMenuItemsBatchAsync(appName: String, menuPaths: [[String]], completion: @escaping ([Bool]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let results = self.clickMenuItemsBatch(appName: appName, menuPaths: menuPaths)
            DispatchQueue.main.async {
                completion(results)
            }
        }
    }
    
    // Clear script cache
    func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.scriptCache.removeAll()
        }
    }
    
    // Get cache size for diagnostics
    func getCacheSize() -> Int {
        var size = 0
        cacheQueue.sync {
            size = scriptCache.count
        }
        return size
    }
    
    // MARK: - State Checking Methods
    
    // Check if menu item is enabled
    func isMenuItemEnabled(appName: String, menuPath: [String]) -> Bool? {
        guard !menuPath.isEmpty else { return nil }
        
        let normalizedPath = menuPath.map { $0.replacingOccurrences(of: "...", with: "…") }
        
        var script = "tell application \"System Events\"\n"
        script += "    tell application process \"\(appName)\"\n"
        script += "        try\n"
        
        if normalizedPath.count == 1 {
            script += "            return enabled of menu bar item \"\(normalizedPath[0])\" of menu bar 1\n"
        } else {
            var menuHierarchy = "menu bar item \"\(normalizedPath[0])\" of menu bar 1"
            
            for i in 1..<normalizedPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(normalizedPath[0])\" of " + menuHierarchy
                }
                
                if i == normalizedPath.count - 1 {
                    script += "            return enabled of menu item \"\(normalizedPath[i])\" of \(menuHierarchy)\n"
                } else {
                    menuHierarchy = "menu item \"\(normalizedPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        script += "        on error\n"
        script += "            return missing value\n"
        script += "        end try\n"
        script += "    end tell\n"
        script += "end tell"
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            
            if error == nil {
                return output.booleanValue
            }
        }
        
        return nil
    }
    
    // Check if menu item is checked
    func isMenuItemChecked(appName: String, menuPath: [String]) -> Bool? {
        guard !menuPath.isEmpty else { return nil }
        
        let normalizedPath = menuPath.map { $0.replacingOccurrences(of: "...", with: "…") }
        
        var script = "tell application \"System Events\"\n"
        script += "    tell application process \"\(appName)\"\n"
        script += "        try\n"
        
        if normalizedPath.count > 1 {
            var menuHierarchy = "menu bar item \"\(normalizedPath[0])\" of menu bar 1"
            
            for i in 1..<normalizedPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(normalizedPath[0])\" of " + menuHierarchy
                }
                
                if i == normalizedPath.count - 1 {
                    script += "            set menuItem to menu item \"\(normalizedPath[i])\" of \(menuHierarchy)\n"
                    script += "            return (value of attribute \"AXMenuItemMarkChar\" of menuItem) is not \"\"\n"
                } else {
                    menuHierarchy = "menu item \"\(normalizedPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        script += "        on error\n"
        script += "            return false\n"
        script += "        end try\n"
        script += "    end tell\n"
        script += "end tell"
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            
            if error == nil {
                return output.booleanValue
            }
        }
        
        return nil
    }
    
    // Get menu item title (for toggle detection)
    func getMenuItemTitle(appName: String, menuPath: [String]) -> String? {
        guard !menuPath.isEmpty else { return nil }
        
        let normalizedPath = menuPath.map { $0.replacingOccurrences(of: "...", with: "…") }
        
        var script = "tell application \"System Events\"\n"
        script += "    tell application process \"\(appName)\"\n"
        script += "        try\n"
        
        if normalizedPath.count == 1 {
            script += "            return title of menu bar item \"\(normalizedPath[0])\" of menu bar 1\n"
        } else {
            var menuHierarchy = "menu bar item \"\(normalizedPath[0])\" of menu bar 1"
            
            for i in 1..<normalizedPath.count {
                if i == 1 {
                    menuHierarchy = "menu \"\(normalizedPath[0])\" of " + menuHierarchy
                }
                
                if i == normalizedPath.count - 1 {
                    script += "            return title of menu item \"\(normalizedPath[i])\" of \(menuHierarchy)\n"
                } else {
                    menuHierarchy = "menu item \"\(normalizedPath[i])\" of " + menuHierarchy
                }
            }
        }
        
        script += "        on error\n"
        script += "            return missing value\n"
        script += "        end try\n"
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