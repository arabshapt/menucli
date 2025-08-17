import Foundation
import ArgumentParser
import ApplicationServices

struct MenuCLI: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "menu",
        abstract: "A CLI tool to interact with macOS menu items with multiple execution methods",
        version: "2.0.0",
        subcommands: [List.self, Click.self, Check.self, Diagnose.self]
    )
}

extension MenuCLI {
    struct List: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "List all menu items for an application"
        )
        
        @Argument(help: "The name of the application")
        var appName: String
        
        @Flag(name: .shortAndLong, help: "Show submenu items")
        var recursive = false
        
        func run() throws {
            let menuHelper = MenuHelper()
            
            guard menuHelper.checkAccessibilityPermissions() else {
                print("❌ This tool requires accessibility permissions.")
                print("Please grant access in System Preferences > Security & Privacy > Privacy > Accessibility")
                throw ExitCode.failure
            }
            
            guard let app = menuHelper.getApplication(named: appName) else {
                print("❌ Application '\(appName)' not found or not running")
                throw ExitCode.failure
            }
            
            print("📋 Menu items for \(appName):")
            menuHelper.listMenuItems(for: app, recursive: recursive)
        }
    }
    
    struct Click: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Execute a menu item using multiple methods with fallback"
        )
        
        @Argument(help: "The name of the application")
        var appName: String
        
        @Argument(help: "The menu path (e.g., 'File > Save' or 'Edit > Copy')")
        var menuPath: String
        
        @Option(name: .shortAndLong, help: "Execution method (pick/show-and-pick/keyboard/selector/click)")
        var method: String?
        
        @Flag(name: .shortAndLong, help: "Try all execution methods in order")
        var tryAll = false
        
        @Flag(name: .shortAndLong, help: "Verbose output showing execution details")
        var verbose = false
        
        @Flag(name: .long, help: "Show execution metrics after completion")
        var metrics = false
        
        @Flag(name: .long, help: "Force non-visual execution (no menus shown)")
        var noVisual = false
        
        func run() throws {
            let menuHelper = MenuHelper()
            menuHelper.verbose = verbose
            
            guard menuHelper.checkAccessibilityPermissions() else {
                print("❌ This tool requires accessibility permissions.")
                print("Please grant access in System Preferences > Security & Privacy > Privacy > Accessibility")
                throw ExitCode.failure
            }
            
            guard let app = menuHelper.getApplication(named: appName) else {
                print("❌ Application '\(appName)' not found or not running")
                throw ExitCode.failure
            }
            
            if verbose {
                print("🔍 Looking for menu item: \(menuPath)")
            }
            
            let components = menuPath.components(separatedBy: " > ")
            
            // Determine execution methods
            var methods: [ExecutionMethod]?
            
            if tryAll {
                methods = ExecutionMethod.allCases
                if verbose {
                    print("📋 Will try all execution methods in order")
                }
            } else if let methodName = method {
                guard let executionMethod = ExecutionMethod(rawValue: methodName) else {
                    print("❌ Invalid execution method: \(methodName)")
                    print("   Valid methods: \(ExecutionMethod.allCases.map { $0.rawValue }.joined(separator: ", "))")
                    throw ExitCode.failure
                }
                methods = [executionMethod]
                if verbose {
                    print("🎯 Using execution method: \(methodName)")
                }
            }
            
            // Execute the menu item
            let success: Bool
            if noVisual {
                if verbose {
                    print("🔇 Using non-visual execution mode")
                }
                success = menuHelper.clickMenuItemNonVisual(app: app, menuPath: components, methods: methods)
            } else {
                success = menuHelper.clickMenuItem(app: app, menuPath: components, methods: methods)
            }
            
            if success {
                print("✅ Successfully executed: \(menuPath)")
            } else {
                print("❌ Failed to execute menu item: \(menuPath)")
                print("   Menu item might not exist, be disabled, or execution methods failed")
                if !tryAll && method == nil {
                    print("   Try using --try-all flag to attempt all execution methods")
                }
                if !noVisual {
                    print("   Try using --no-visual flag for silent execution")
                }
                throw ExitCode.failure
            }
        }
    }
    
    struct Check: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Check if a menu item exists"
        )
        
        @Argument(help: "The name of the application")
        var appName: String
        
        @Argument(help: "The menu path (e.g., 'File > Save')")
        var menuPath: String
        
        @Flag(name: .shortAndLong, help: "Quiet mode (exit code only)")
        var quiet = false
        
        @Flag(name: .shortAndLong, help: "Verbose output")
        var verbose = false
        
        func run() throws {
            let menuHelper = MenuHelper()
            menuHelper.verbose = verbose
            
            guard menuHelper.checkAccessibilityPermissions() else {
                if !quiet {
                    print("❌ This tool requires accessibility permissions.")
                }
                throw ExitCode.failure
            }
            
            guard let app = menuHelper.getApplication(named: appName) else {
                if !quiet {
                    print("❌ Application '\(appName)' not found")
                }
                throw ExitCode.failure
            }
            
            let components = menuPath.components(separatedBy: " > ")
            
            if verbose && !quiet {
                print("🔍 Checking menu path: \(menuPath)")
                print("   Components: \(components)")
            }
            
            if menuHelper.menuItemExists(app: app, menuPath: components) {
                if !quiet {
                    print("✅ Menu item exists: \(menuPath)")
                }
                throw ExitCode.success
            } else {
                if !quiet {
                    print("❌ Menu item not found: \(menuPath)")
                }
                throw ExitCode.failure
            }
        }
    }
    
    struct Diagnose: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Diagnose and test all execution methods on a menu item"
        )
        
        @Argument(help: "The name of the application")
        var appName: String
        
        @Argument(help: "The menu path (e.g., 'File > Save')")
        var menuPath: String
        
        @Flag(name: .shortAndLong, help: "Detailed diagnostic output")
        var verbose = false
        
        @Flag(name: .long, help: "Show execution metrics and performance")
        var metrics = false
        
        @Flag(name: .long, help: "Test keyboard shortcut extraction only")
        var keyboardOnly = false
        
        func run() throws {
            let menuHelper = MenuHelper()
            menuHelper.verbose = true // Always verbose for diagnostics
            
            let keyboardHelper = KeyboardHelper()
            let nsMenuBridge = NSMenuBridge()
            
            print("🔬 Diagnosing menu item execution methods")
            print("─────────────────────────────────────────")
            print("Application: \(appName)")
            print("Menu Path: \(menuPath)")
            print("")
            
            // Check permissions
            guard menuHelper.checkAccessibilityPermissions() else {
                print("❌ Missing accessibility permissions")
                print("Please grant access in System Preferences > Security & Privacy > Privacy > Accessibility")
                throw ExitCode.failure
            }
            
            if !keyboardHelper.checkKeyboardPermissions() {
                print("⚠️  Missing keyboard simulation permissions")
                print(keyboardHelper.getPermissionInstructions())
                print("")
            }
            
            guard let app = menuHelper.getApplication(named: appName) else {
                print("❌ Application '\(appName)' not found or not running")
                throw ExitCode.failure
            }
            
            let components = menuPath.components(separatedBy: " > ")
            
            // Find the menu item first
            guard let menuBar = getMenuBar(for: app) else {
                print("❌ Could not access menu bar")
                throw ExitCode.failure
            }
            
            guard let menuItem = findMenuItem(menuBar: menuBar, menuPath: components) else {
                print("❌ Menu item not found: \(menuPath)")
                throw ExitCode.failure
            }
            
            print("✅ Menu item found")
            
            // Test keyboard shortcut extraction
            if let shortcut = keyboardHelper.extractKeyboardShortcut(from: menuItem) {
                print("⌨️  Keyboard shortcut: \(shortcut.description)")
                
                if keyboardOnly {
                    print("\n🧪 Testing keyboard shortcut simulation...")
                    if keyboardHelper.simulateKeyboardShortcut(shortcut) {
                        print("✅ Keyboard shortcut simulation succeeded")
                    } else {
                        print("❌ Keyboard shortcut simulation failed")
                    }
                    return
                }
            } else {
                print("❌ No keyboard shortcut found")
            }
            
            // Test NSMenuItem bridge
            if let action = nsMenuBridge.getMenuItemAction(from: menuItem, appName: appName) {
                print("🎯 NSMenuItem action: \(action.selector?.description ?? "unknown")")
                print("   Target: \(String(describing: action.target))")
                print("   Enabled: \(action.enabled)")
            } else {
                print("❌ Could not resolve NSMenuItem action")
            }
            
            print("")
            print("🧪 Testing all execution methods...")
            print("─────────────────────────────────────────")
            
            // Create execution strategy with verbose mode
            let strategy = ExecutionStrategy(verbose: true)
            
            // Test execution
            let result = strategy.execute(element: menuItem, using: menuHelper)
            
            print("")
            print("📊 Execution Result:")
            print(result.summary)
            
            if metrics {
                print("")
                strategy.getMetrics().printReport()
            }
            
            if !result.success {
                throw ExitCode.failure
            }
        }
        
        // Helper methods for diagnosis
        private func getMenuBar(for app: AXUIElement) -> AXUIElement? {
            var menuBarRef: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(app, kAXMenuBarAttribute as CFString, &menuBarRef)
            
            guard result == .success else { return nil }
            return menuBarRef as! AXUIElement?
        }
        
        private func findMenuItem(menuBar: AXUIElement, menuPath: [String]) -> AXUIElement? {
            guard !menuPath.isEmpty else { return nil }
            
            var currentElement: AXUIElement? = menuBar
            
            for (index, menuTitle) in menuPath.enumerated() {
                guard let element = currentElement else { return nil }
                
                if index == 0 {
                    currentElement = findMenuBarItem(in: element, withTitle: menuTitle)
                } else {
                    if let menuItem = currentElement {
                        currentElement = findMenuItem(in: menuItem, withTitle: menuTitle)
                    }
                }
                
                if currentElement == nil {
                    return nil
                }
            }
            
            return currentElement
        }
        
        private func findMenuBarItem(in menuBar: AXUIElement, withTitle title: String) -> AXUIElement? {
            var childrenRef: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(menuBar, kAXChildrenAttribute as CFString, &childrenRef)
            
            guard result == .success, let children = childrenRef as? [AXUIElement] else { return nil }
            
            for child in children {
                if let itemTitle = getTitle(of: child), itemTitle == title {
                    return child
                }
            }
            
            return nil
        }
        
        private func findMenuItem(in parentItem: AXUIElement, withTitle title: String) -> AXUIElement? {
            var menuRef: CFTypeRef?
            let menuResult = AXUIElementCopyAttributeValue(parentItem, "AXMenu" as CFString, &menuRef)
            
            guard menuResult == .success, let menu = menuRef else { return nil }
            
            var childrenRef: CFTypeRef?
            let childrenResult = AXUIElementCopyAttributeValue(menu as! AXUIElement, kAXChildrenAttribute as CFString, &childrenRef)
            
            guard childrenResult == .success, let children = childrenRef as? [AXUIElement] else { return nil }
            
            for child in children {
                if let itemTitle = getTitle(of: child), itemTitle == title {
                    return child
                }
            }
            
            return nil
        }
        
        private func getTitle(of element: AXUIElement) -> String? {
            var titleRef: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &titleRef)
            
            guard result == .success else { return nil }
            return titleRef as? String
        }
    }
}

MenuCLI.main()