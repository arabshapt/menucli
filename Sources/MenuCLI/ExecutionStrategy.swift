import Foundation
import ApplicationServices

// Strategy for menu item execution with configurable fallback chain
class ExecutionStrategy {
    
    // Default execution order (most reliable to least)
    static let defaultOrder: [ExecutionMethod] = [
        .pick,           // Most direct, Raycast-style
        .showAndPick,    // Show menu programmatically then pick
        .keyboard,       // Use keyboard shortcut if available
        .selector,       // NSMenuItem selector (requires bridging)
        .click          // Traditional click (visible, slowest)
    ]
    
    // Fast execution order (no visual feedback)
    static let fastOrder: [ExecutionMethod] = [
        .pick,
        .keyboard,
        .selector
    ]
    
    // Compatible execution order (for problematic apps)
    static let compatibleOrder: [ExecutionMethod] = [
        .click,          // Most compatible
        .showAndPick,
        .pick
    ]
    
    private var preferredOrder: [ExecutionMethod]
    private var verbose: Bool
    private var metrics: ExecutionMetrics
    var menuShowDelay: TimeInterval = 0.02 // Reduced from 0.05
    
    init(order: [ExecutionMethod]? = nil, verbose: Bool = false) {
        self.preferredOrder = order ?? ExecutionStrategy.defaultOrder
        self.verbose = verbose
        self.metrics = ExecutionMetrics()
    }
    
    // Execute menu item with strategy
    func execute(element: AXUIElement, using helper: MenuHelper) -> ExecutionResult {
        let startTime = Date()
        
        for method in preferredOrder {
            if verbose {
                print("→ Attempting \(method.rawValue) method...")
            }
            
            let methodStart = Date()
            let success = executeMethod(method, on: element, using: helper)
            let methodDuration = Date().timeIntervalSince(methodStart)
            
            metrics.record(method: method, success: success, duration: methodDuration)
            
            if success {
                let totalDuration = Date().timeIntervalSince(startTime)
                if verbose {
                    print("✓ Success with \(method.rawValue) in \(String(format: "%.3f", methodDuration))s")
                }
                return ExecutionResult(
                    success: true,
                    method: method,
                    duration: totalDuration,
                    attemptedMethods: metrics.attempts
                )
            } else if verbose {
                print("✗ \(method.rawValue) failed")
            }
        }
        
        let totalDuration = Date().timeIntervalSince(startTime)
        return ExecutionResult(
            success: false,
            method: nil,
            duration: totalDuration,
            attemptedMethods: metrics.attempts
        )
    }
    
    // Execute specific method
    private func executeMethod(_ method: ExecutionMethod, on element: AXUIElement, using helper: MenuHelper) -> Bool {
        switch method {
        case .pick:
            return performDirectPick(on: element)
        case .showAndPick:
            return performShowAndPick(on: element)
        case .keyboard:
            return performKeyboardShortcut(on: element, using: helper)
        case .selector:
            return performSelectorAction(on: element)
        case .click:
            return performClick(on: element)
        }
    }
    
    // Direct pick without visual feedback
    private func performDirectPick(on element: AXUIElement) -> Bool {
        let result = AXUIElementPerformAction(element, "AXPick" as CFString)
        return result == .success
    }
    
    // Show menu programmatically then pick
    private func performShowAndPick(on element: AXUIElement) -> Bool {
        // Try to show menu without visual display
        var showResult = AXUIElementPerformAction(element, "AXShowMenu" as CFString)
        
        if showResult != .success {
            // Try alternate show action
            showResult = AXUIElementPerformAction(element, "AXShowAlternateUI" as CFString)
        }
        
        if showResult == .success {
            // Small delay to ensure menu is ready
            Thread.sleep(forTimeInterval: menuShowDelay)
            
            // Now pick the item
            let pickResult = AXUIElementPerformAction(element, "AXPick" as CFString)
            return pickResult == .success
        }
        
        return false
    }
    
    // Use keyboard shortcut if available
    private func performKeyboardShortcut(on element: AXUIElement, using helper: MenuHelper) -> Bool {
        // This will be implemented with KeyboardHelper
        return false
    }
    
    // Use NSMenuItem selector
    private func performSelectorAction(on element: AXUIElement) -> Bool {
        // This will be implemented with NSMenuBridge
        return false
    }
    
    // Traditional click (visible)
    private func performClick(on element: AXUIElement) -> Bool {
        let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
        return result == .success
    }
    
    // Get execution metrics
    func getMetrics() -> ExecutionMetrics {
        return metrics
    }
    
    // Update preferred order based on success rates
    func optimizeOrder() {
        let successRates = metrics.getSuccessRates()
        preferredOrder.sort { method1, method2 in
            let rate1 = successRates[method1] ?? 0
            let rate2 = successRates[method2] ?? 0
            return rate1 > rate2
        }
        
        if verbose {
            print("Optimized execution order based on success rates:")
            for method in preferredOrder {
                if let rate = successRates[method] {
                    print("  - \(method.rawValue): \(String(format: "%.1f", rate * 100))% success")
                }
            }
        }
    }
}

// Result of execution attempt
struct ExecutionResult {
    let success: Bool
    let method: ExecutionMethod?
    let duration: TimeInterval
    let attemptedMethods: [(ExecutionMethod, Bool)]
    
    var summary: String {
        if success, let method = method {
            return "Successfully executed using \(method.rawValue) in \(String(format: "%.3f", duration))s"
        } else {
            let attempts = attemptedMethods.map { $0.0.rawValue }.joined(separator: ", ")
            return "Failed after trying: \(attempts) (\(String(format: "%.3f", duration))s)"
        }
    }
}

// Track execution metrics for optimization
class ExecutionMetrics {
    private var successCount: [ExecutionMethod: Int] = [:]
    private var failureCount: [ExecutionMethod: Int] = [:]
    private var totalDuration: [ExecutionMethod: TimeInterval] = [:]
    var attempts: [(ExecutionMethod, Bool)] = []
    
    func record(method: ExecutionMethod, success: Bool, duration: TimeInterval) {
        attempts.append((method, success))
        
        if success {
            successCount[method] = (successCount[method] ?? 0) + 1
        } else {
            failureCount[method] = (failureCount[method] ?? 0) + 1
        }
        
        totalDuration[method] = (totalDuration[method] ?? 0) + duration
    }
    
    func getSuccessRates() -> [ExecutionMethod: Double] {
        var rates: [ExecutionMethod: Double] = [:]
        
        for method in ExecutionMethod.allCases {
            let successes = Double(successCount[method] ?? 0)
            let failures = Double(failureCount[method] ?? 0)
            let total = successes + failures
            
            if total > 0 {
                rates[method] = successes / total
            }
        }
        
        return rates
    }
    
    func getAverageDuration() -> [ExecutionMethod: TimeInterval] {
        var averages: [ExecutionMethod: TimeInterval] = [:]
        
        for method in ExecutionMethod.allCases {
            let total = (successCount[method] ?? 0) + (failureCount[method] ?? 0)
            if total > 0, let duration = totalDuration[method] {
                averages[method] = duration / Double(total)
            }
        }
        
        return averages
    }
    
    func printReport() {
        print("\n📊 Execution Metrics Report:")
        print("─────────────────────────────")
        
        let successRates = getSuccessRates()
        let avgDurations = getAverageDuration()
        
        for method in ExecutionMethod.allCases {
            let rate = successRates[method] ?? 0
            let duration = avgDurations[method] ?? 0
            let total = (successCount[method] ?? 0) + (failureCount[method] ?? 0)
            
            if total > 0 {
                print("\n\(method.rawValue):")
                print("  Success Rate: \(String(format: "%.1f", rate * 100))%")
                print("  Avg Duration: \(String(format: "%.3f", duration))s")
                print("  Total Attempts: \(total)")
            }
        }
    }
}