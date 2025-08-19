import Foundation
import ApplicationServices
import Carbon

// Helper class for keyboard shortcut extraction and simulation
class KeyboardHelper {
    
    // Enable verbose logging for debugging shortcut recognition
    var verbose: Bool = false
    
    // Helper method for verbose logging
    private func log(_ message: String) {
        if verbose {
            print("🔧 KeyboardHelper: \(message)")
        }
    }
    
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
    
    // Extract keyboard shortcut from AXUIElement menu item using two-stage approach
    func extractKeyboardShortcut(from element: AXUIElement) -> KeyboardShortcut? {
        log("Attempting to extract keyboard shortcut from menu item")
        
        // Debug: Discover all available AX attributes (only in verbose mode)
        if verbose {
            discoverAXAttributes(for: element)
        }
        
        // Stage 1: Try title parsing (most reliable - uses visible text)
        log("Stage 1: Trying title parsing with enhanced discovery")
        if let shortcut = extractShortcutFromTitle(element) {
            log("✅ Successfully extracted shortcut from title: \(shortcut.description)")
            return shortcut
        }
        log("❌ Stage 1 failed - no shortcut found in title")
        
        // Stage 2: Fall back to semantic AX attributes (with workaround for macOS bug)
        log("Stage 2: Falling back to AX attributes with workaround")
        if let shortcut = extractShortcutFromAXAttributes(element) {
            log("✅ Successfully extracted shortcut using AX attributes: \(shortcut.description)")
            return shortcut
        }
        log("❌ Stage 2 failed - AX attributes unreliable")
        
        log("❌ Both extraction methods failed - no shortcut available")
        return nil
    }
    
    // Comprehensive discovery of all possible accessibility information
    private func discoverAXAttributes(for element: AXUIElement) {
        log("🔍 Starting comprehensive accessibility discovery:")
        
        // 1. Check all available attributes
        discoverStandardAttributes(for: element)
        
        // 2. Try many additional possible attribute names
        discoverExtendedAttributes(for: element)
        
        // 3. Explore child elements
        discoverChildElements(for: element)
        
        // 4. Try advanced accessibility techniques
        tryAdvancedTextExtraction(for: element)
        
        // 5. Analyze text content in detail
        analyzeTextAttributes(for: element)
        
        log("🔍 Comprehensive discovery complete")
    }
    
    // Standard attribute discovery (existing logic)
    private func discoverStandardAttributes(for element: AXUIElement) {
        log("📋 Standard attributes:")
        
        var attributeNamesRef: CFArray?
        let result = AXUIElementCopyAttributeNames(element, &attributeNamesRef)
        
        guard result == .success, let attributeNames = attributeNamesRef as? [String] else {
            log("❌ Failed to get attribute names")
            return
        }
        
        log("   Found \(attributeNames.count) available attributes")
        
        for attributeName in attributeNames.sorted() {
            var valueRef: CFTypeRef?
            let valueResult = AXUIElementCopyAttributeValue(element, attributeName as CFString, &valueRef)
            
            if valueResult == .success {
                let valueDescription = String(describing: valueRef)
                log("  ✅ \(attributeName): \(valueDescription)")
                
                if attributeName.lowercased().contains("cmd") || 
                   attributeName.lowercased().contains("key") ||
                   attributeName.lowercased().contains("shortcut") ||
                   attributeName.lowercased().contains("equivalent") {
                    log("    🔑 ⭐ SHORTCUT-RELATED: \(attributeName) = \(valueDescription)")
                }
            } else {
                log("  ❌ \(attributeName): failed to read")
            }
        }
    }
    
    // Try many additional possible attribute names, focusing on complete title text
    private func discoverExtendedAttributes(for element: AXUIElement) {
        log("🔍 Enhanced title discovery (looking for complete titles with shortcuts):")
        
        let titleFocusedAttributes = [
            // Enhanced title attributes - these are most likely to contain full display text
            "AXDisplayString", "AXFormattedText", "AXAttributedString", "AXCompleteTitle",
            "AXFullTitle", "AXVisibleText", "AXTextContent", "AXDisplayText",
            "AXStringForRange", "AXFullText", "AXRenderedText", "AXMenuText",
            
            // Menu-specific title variants
            "AXMenuItemDisplayText", "AXMenuItemFullTitle", "AXMenuItemText",
            "AXMenuItemDisplayString", "AXMenuItemFormattedText", "AXMenuItemVisibleText",
            
            // Alternative text representations
            "AXLabel", "AXDescription", "AXHelp", "AXValue", "AXValueDescription",
            "AXPlaceholderValue", "AXSelectedText", "AXVisibleCharacterRange",
            
            // System-level text attributes
            "AXTitleUIElement", "AXAccessibilityLabel", "AXAccessibilityTitle",
            "AXLocalizedTitle", "AXDisplayLabel", "AXPresentationText",
            
            // Framework-specific text attributes
            "AXCocooaTitle", "AXNSMenuTitle", "AXElectronTitle", "AXWebTitle",
            "AXApplicationTitle", "AXNativeTitle", "AXUIKitTitle",
            
            // Legacy/compatibility attributes
            "AXTitleAttribute", "AXNameAttribute", "AXAccessibilityName",
            "AXDisplayName", "AXShownText", "AXPrintableText"
        ]
        
        for attribute in titleFocusedAttributes {
            var valueRef: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &valueRef)
            
            if result == .success {
                let valueDescription = String(describing: valueRef)
                log("  ✅ \(attribute): \(valueDescription)")
                
                // Special attention to attributes that might contain shortcut symbols
                if let stringValue = valueRef as? String {
                    if stringValue.contains("⌘") || stringValue.contains("⇧") || stringValue.contains("⌥") || stringValue.contains("⌃") {
                        log("    🎯 ⭐ TITLE WITH SHORTCUT SYMBOLS FOUND: \(attribute) = '\(stringValue)'")
                    } else if stringValue.count > 10 { // Longer strings might contain shortcuts
                        log("    📝 EXTENDED TITLE FOUND: \(attribute) = '\(stringValue)'")
                    }
                }
            }
        }
    }
    
    // Explore child elements that might contain shortcut text
    private func discoverChildElements(for element: AXUIElement) {
        log("👶 Child elements:")
        
        var childrenRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &childrenRef)
        
        guard result == .success, let children = childrenRef as? [AXUIElement] else {
            log("   No child elements found")
            return
        }
        
        log("   Found \(children.count) child elements:")
        
        for (index, child) in children.enumerated() {
            log("   Child \(index + 1):")
            
            // Check child's role
            var roleRef: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef)
            let role = roleRef as? String ?? "unknown"
            log("     Role: \(role)")
            
            // Check child's title/value for shortcut text
            var titleRef: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXTitleAttribute as CFString, &titleRef)
            if let title = titleRef as? String, !title.isEmpty {
                log("     Title: '\(title)'")
                
                // Check if this child contains shortcut symbols
                if title.contains("⌘") || title.contains("⇧") || title.contains("⌥") || title.contains("⌃") {
                    log("     🔍 ⭐ CHILD CONTAINS SHORTCUT SYMBOLS: '\(title)'")
                }
            }
            
            // Check child's value
            var valueRef: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXValueAttribute as CFString, &valueRef)
            if let value = valueRef as? String, !value.isEmpty {
                log("     Value: '\(value)'")
                
                if value.contains("⌘") || value.contains("⇧") || value.contains("⌥") || value.contains("⌃") {
                    log("     🔍 ⭐ CHILD VALUE CONTAINS SHORTCUT SYMBOLS: '\(value)'")
                }
            }
            
            // Check child's description
            var descRef: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXDescriptionAttribute as CFString, &descRef)
            if let desc = descRef as? String, !desc.isEmpty {
                log("     Description: '\(desc)'")
                
                if desc.contains("⌘") || desc.contains("⇧") || desc.contains("⌥") || desc.contains("⌃") {
                    log("     🔍 ⭐ CHILD DESCRIPTION CONTAINS SHORTCUT SYMBOLS: '\(desc)'")
                }
            }
        }
    }
    
    // Try advanced accessibility techniques for text extraction
    private func tryAdvancedTextExtraction(for element: AXUIElement) {
        log("🧪 Advanced accessibility techniques:")
        
        // 1. Try AXStringForRange with different ranges
        tryStringForRange(element)
        
        // 2. Try parameterized attributes
        tryParameterizedAttributes(element)
        
        // 3. Try getting attributed string
        tryAttributedString(element)
    }
    
    private func tryStringForRange(_ element: AXUIElement) {
        log("  📏 Trying AXStringForRange:")
        
        // First get the visible character range
        var rangeRef: CFTypeRef?
        let rangeResult = AXUIElementCopyAttributeValue(element, "AXVisibleCharacterRange" as CFString, &rangeRef)
        
        if rangeResult == .success, let rangeValue = rangeRef {
            var range = CFRange()
            if AXValueGetValue(rangeValue as! AXValue, .cfRange, &range) {
                log("    Found visible range: location=\(range.location), length=\(range.length)")
                
                // Try to get string for this range
                let cfRange = AXValueCreate(.cfRange, &range)!
                var stringRef: CFTypeRef?
                let stringResult = AXUIElementCopyParameterizedAttributeValue(
                    element, 
                    "AXStringForRange" as CFString, 
                    cfRange, 
                    &stringRef
                )
                
                if stringResult == .success, let stringValue = stringRef as? String {
                    log("    🎯 AXStringForRange result: '\(stringValue)'")
                    if stringValue.contains("⌘") || stringValue.contains("⇧") || stringValue.contains("⌥") || stringValue.contains("⌃") {
                        log("    🎯 ⭐ SHORTCUT SYMBOLS IN RANGE: '\(stringValue)'")
                    }
                }
            }
        }
        
        // Also try a broad range to capture everything
        var fullRange = CFRange(location: 0, length: 1000)
        let cfFullRange = AXValueCreate(.cfRange, &fullRange)!
        var fullStringRef: CFTypeRef?
        let fullResult = AXUIElementCopyParameterizedAttributeValue(
            element,
            "AXStringForRange" as CFString,
            cfFullRange,
            &fullStringRef
        )
        
        if fullResult == .success, let fullString = fullStringRef as? String {
            log("    🎯 Full range result: '\(fullString)'")
            if fullString.contains("⌘") || fullString.contains("⇧") || fullString.contains("⌥") || fullString.contains("⌃") {
                log("    🎯 ⭐ SHORTCUT SYMBOLS IN FULL RANGE: '\(fullString)'")
            }
        }
    }
    
    private func tryParameterizedAttributes(_ element: AXUIElement) {
        log("  🔧 Trying parameterized attributes:")
        
        let parameterizedAttributes = [
            "AXStringForRange",
            "AXRTFForRange",
            "AXAttributedStringForRange",
            "AXStyleRangeForIndex",
            "AXLineForIndex"
        ]
        
        for attribute in parameterizedAttributes {
            var nameListRef: CFArray?
            let result = AXUIElementCopyParameterizedAttributeNames(element, &nameListRef)
            
            if result == .success, let nameList = nameListRef as? [String] {
                if nameList.contains(attribute) {
                    log("    ✅ Parameterized attribute available: \(attribute)")
                } else {
                    log("    ❌ Parameterized attribute not available: \(attribute)")
                }
            }
        }
    }
    
    private func tryAttributedString(_ element: AXUIElement) {
        log("  📜 Trying attributed string:")
        
        var attributedStringRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, "AXAttributedString" as CFString, &attributedStringRef)
        
        if result == .success {
            log("    ✅ AXAttributedString available: \(String(describing: attributedStringRef))")
            
            if let attributedString = attributedStringRef as? NSAttributedString {
                let fullString = attributedString.string
                log("    📝 Attributed string text: '\(fullString)'")
                
                if fullString.contains("⌘") || fullString.contains("⇧") || fullString.contains("⌥") || fullString.contains("⌃") {
                    log("    🎯 ⭐ SHORTCUT SYMBOLS IN ATTRIBUTED STRING: '\(fullString)'")
                }
                
                // Also check for attributes that might contain shortcut info
                let fullRange = NSRange(location: 0, length: fullString.count)
                attributedString.enumerateAttributes(in: fullRange, options: []) { attributes, range, _ in
                    for (key, value) in attributes {
                        log("    🏷️  Attribute \(key): \(value) (range: \(range))")
                    }
                }
            }
        } else {
            log("    ❌ AXAttributedString not available")
        }
    }
    
    // Analyze text attributes in detail
    private func analyzeTextAttributes(for element: AXUIElement) {
        log("📝 Detailed text analysis:")
        
        // Get the title and analyze it character by character
        var titleRef: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &titleRef)
        
        if let title = titleRef as? String {
            log("   Title: '\(title)'")
            log("   Length: \(title.count) characters")
            
            // Show Unicode codepoints for each character
            let unicodePoints = title.unicodeScalars.map { "U+\(String($0.value, radix: 16, uppercase: true))" }
            log("   Unicode: \(unicodePoints.joined(separator: " "))")
            
            // Check for non-printable or special characters
            let nonPrintable = title.unicodeScalars.filter { !$0.isASCII || $0.value < 32 || $0.value == 127 }
            if !nonPrintable.isEmpty {
                log("   🔍 Non-printable characters found: \(nonPrintable.map { "U+\(String($0.value, radix: 16))" })")
            }
            
            // Check for modifier symbols
            let modifierChars = title.filter { "⌘⇧⌥⌃".contains($0) }
            if !modifierChars.isEmpty {
                log("   🔍 ⭐ MODIFIER SYMBOLS FOUND IN TITLE: \(Array(modifierChars))")
            }
            
            // Look for patterns that might be shortcuts
            let patterns = [
                #"⌘[A-Za-z0-9]"#,
                #"[⌘⇧⌥⌃]+[A-Za-z0-9]"#,
                #"Cmd\+[A-Za-z0-9]"#,
                #"\([⌘⇧⌥⌃A-Za-z0-9+\s]+\)"#
            ]
            
            for pattern in patterns {
                if let range = title.range(of: pattern, options: .regularExpression) {
                    let match = String(title[range])
                    log("   🔍 ⭐ SHORTCUT PATTERN FOUND: '\(match)'")
                }
            }
        }
    }
    
    
    // Primary method: Extract from standard AX attributes
    private func extractShortcutFromAXAttributes(_ element: AXUIElement) -> KeyboardShortcut? {
        log("🔍 Reading AX attributes for shortcut extraction")
        
        // Try to get the keyboard shortcut character
        var cmdCharRef: CFTypeRef?
        let cmdCharResult = AXUIElementCopyAttributeValue(element, "AXMenuItemCmdChar" as CFString, &cmdCharRef)
        
        log("AXMenuItemCmdChar result: \(cmdCharResult == .success ? "success" : "failed")")
        
        guard cmdCharResult == .success else {
            log("❌ Failed to read AXMenuItemCmdChar attribute")
            return nil
        }
        
        guard let cmdChar = cmdCharRef as? String else {
            log("❌ AXMenuItemCmdChar is not a string: \(String(describing: cmdCharRef))")
            return nil
        }
        
        guard !cmdChar.isEmpty else {
            log("❌ AXMenuItemCmdChar is empty")
            return nil
        }
        
        log("✅ Found character: '\(cmdChar)' (Unicode: \(cmdChar.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: ", ")))")
        
        // Get modifier flags
        var modifiersRef: CFTypeRef?
        let modifiersResult = AXUIElementCopyAttributeValue(element, "AXMenuItemCmdModifiers" as CFString, &modifiersRef)
        
        log("AXMenuItemCmdModifiers result: \(modifiersResult == .success ? "success" : "failed")")
        
        var modifiers: CGEventFlags = []
        if modifiersResult == .success {
            if let modifiersNum = modifiersRef as? NSNumber {
                let rawValue = modifiersNum.intValue
                log("✅ Found modifier value: \(rawValue) (binary: \(String(rawValue, radix: 2)))")
                modifiers = parseModifierFlags(from: rawValue)
                log("Parsed modifiers: \(formatModifiers(modifiers))")
            } else {
                log("❌ AXMenuItemCmdModifiers is not a number: \(String(describing: modifiersRef))")
            }
        } else {
            log("❌ Failed to read AXMenuItemCmdModifiers attribute")
        }
        
        // Handle macOS system bug: AXMenuItemCmdModifiers consistently returns 0
        // When AXMenuItemCmdChar exists, it indicates a Command shortcut
        if modifiers.isEmpty {
            log("⚠️ AXMenuItemCmdModifiers=0 detected - applying macOS accessibility workaround")
            log("   Since AXMenuItemCmdChar exists, inferring Command modifier")
            modifiers = .maskCommand
            log("✅ Applied Command modifier workaround")
        }
        
        // Normalize the character (handle Unicode symbols)
        let normalizedChar = normalizeShortcutCharacter(cmdChar)
        log("Normalized character: '\(cmdChar)' -> '\(normalizedChar)'")
        
        // Convert character to key code
        guard let keyCode = characterToKeyCode(normalizedChar) else {
            log("❌ Failed to convert character '\(normalizedChar)' to key code")
            return nil
        }
        
        let shortcut = KeyboardShortcut(character: normalizedChar, modifiers: modifiers, keyCode: keyCode)
        log("✅ Successfully created shortcut: \(shortcut.description)")
        
        return shortcut
    }
    
    // Helper method to format modifiers for logging
    private func formatModifiers(_ modifiers: CGEventFlags) -> String {
        var parts: [String] = []
        
        if modifiers.contains(.maskCommand) { parts.append("⌘") }
        if modifiers.contains(.maskShift) { parts.append("⇧") }
        if modifiers.contains(.maskAlternate) { parts.append("⌥") }
        if modifiers.contains(.maskControl) { parts.append("⌃") }
        
        return parts.isEmpty ? "none" : parts.joined(separator: "+")
    }
    
    // Primary method: Extract from menu item title using enhanced discovery
    private func extractShortcutFromTitle(_ element: AXUIElement) -> KeyboardShortcut? {
        log("🔍 Enhanced title extraction starting...")
        
        // Try multiple title sources in order of reliability
        let titleSources = [
            "AXDisplayString", "AXFormattedText", "AXAttributedString", 
            "AXCompleteTitle", "AXFullTitle", "AXVisibleText", "AXTextContent",
            "AXDisplayText", "AXMenuText", "AXMenuItemDisplayText",
            "AXMenuItemFullTitle", "AXMenuItemText", kAXTitleAttribute as String  // Standard title last
        ]
        
        for titleSource in titleSources {
            if let title = extractTitleFromSource(element, source: titleSource) {
                log("  Trying title from \(titleSource): '\(title)'")
                
                if let shortcut = parseShortcutFromMenuTitle(title) {
                    log("✅ Found shortcut in \(titleSource): \(shortcut.description)")
                    return shortcut
                }
            }
        }
        
        // Try advanced techniques if standard attributes fail
        if let shortcut = tryAdvancedTitleExtraction(element) {
            log("✅ Found shortcut using advanced techniques: \(shortcut.description)")
            return shortcut
        }
        
        log("❌ No shortcuts found in any title source")
        return nil
    }
    
    private func extractTitleFromSource(_ element: AXUIElement, source: String) -> String? {
        var titleRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, source as CFString, &titleRef)
        
        guard result == .success else { return nil }
        
        // Handle different return types
        if let stringValue = titleRef as? String {
            return stringValue.isEmpty ? nil : stringValue
        } else if let attributedString = titleRef as? NSAttributedString {
            let string = attributedString.string
            return string.isEmpty ? nil : string
        }
        
        return nil
    }
    
    private func tryAdvancedTitleExtraction(_ element: AXUIElement) -> KeyboardShortcut? {
        log("  🧪 Trying advanced title extraction techniques...")
        
        // 1. Try AXStringForRange with broad range
        if let shortcut = tryStringForRangeExtraction(element) {
            return shortcut
        }
        
        // 2. Try child elements for shortcut text
        if let shortcut = tryChildElementExtraction(element) {
            return shortcut
        }
        
        return nil
    }
    
    private func tryStringForRangeExtraction(_ element: AXUIElement) -> KeyboardShortcut? {
        // Try to get full text using AXStringForRange
        var fullRange = CFRange(location: 0, length: 1000)
        let cfFullRange = AXValueCreate(.cfRange, &fullRange)!
        var stringRef: CFTypeRef?
        let result = AXUIElementCopyParameterizedAttributeValue(
            element,
            "AXStringForRange" as CFString,
            cfFullRange,
            &stringRef
        )
        
        if result == .success, let fullString = stringRef as? String {
            log("    AXStringForRange result: '\(fullString)'")
            return parseShortcutFromMenuTitle(fullString)
        }
        
        return nil
    }
    
    private func tryChildElementExtraction(_ element: AXUIElement) -> KeyboardShortcut? {
        // Look through child elements for shortcut text
        var childrenRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &childrenRef)
        
        guard result == .success, let children = childrenRef as? [AXUIElement] else {
            return nil
        }
        
        for child in children {
            // Try title from child
            if let childTitle = extractTitleFromSource(child, source: kAXTitleAttribute as String) {
                if let shortcut = parseShortcutFromMenuTitle(childTitle) {
                    log("    Found shortcut in child element: \(shortcut.description)")
                    return shortcut
                }
            }
            
            // Try value from child
            if let childTitle = extractTitleFromSource(child, source: kAXValueAttribute as String) {
                if let shortcut = parseShortcutFromMenuTitle(childTitle) {
                    log("    Found shortcut in child value: \(shortcut.description)")
                    return shortcut
                }
            }
        }
        
        return nil
    }
    
    
    // Parse shortcut from menu title (e.g., "Save    ⌘S" -> "⌘S") - Enhanced for reliability
    private func parseShortcutFromMenuTitle(_ title: String) -> KeyboardShortcut? {
        log("🔍 Parsing shortcut from menu title: '\(title)'")
        
        // Common patterns in menu titles - ordered by reliability:
        // "Menu Item    ⌘X" (Unicode symbols - most reliable)
        // "Menu Item (⌘X)" (parentheses with symbols)
        // "Menu Item        Cmd+X" (text-based)
        // "Menu Item [Ctrl+X]" (brackets with text)
        
        let patterns = [
            // Pattern 1: Unicode symbols with spaces "Title    ⌘X", "Title\t⌘⇧N"
            (regex: #"\s{2,}([⌘⇧⌥⌃]+[A-Za-z0-9F]+)"#, description: "Unicode symbols with spaces"),
            
            // Pattern 2: Unicode symbols in parentheses "Title (⌘X)"
            (regex: #"\(([⌘⇧⌥⌃]+[A-Za-z0-9F]+)\)"#, description: "Unicode symbols in parentheses"),
            
            // Pattern 3: Mixed unicode and text "Title    ⌘Shift+F"
            (regex: #"\s{2,}([⌘⇧⌥⌃]+[A-Za-z0-9+\-\s]+)"#, description: "Mixed unicode and text"),
            
            // Pattern 4: Text-based with plus "Title    Cmd+X", "Title    Shift+Cmd+N"
            (regex: #"\s{2,}((?:Cmd|Command|Shift|Alt|Option|Ctrl|Control)\+[A-Za-z0-9F]+)"#, description: "Text-based with plus"),
            
            // Pattern 5: Text-based in brackets "[Ctrl+X]"
            (regex: #"\[([A-Za-z0-9+\s]+)\]"#, description: "Text-based in brackets"),
            
            // Pattern 6: Text-based in parentheses "(Cmd+X)"
            (regex: #"\(([A-Za-z0-9+\s]+)\)"#, description: "Text-based in parentheses"),
            
            // Pattern 7: End of title shortcuts "Title⌘X" (no spaces)
            (regex: #"([⌘⇧⌥⌃]+[A-Za-z0-9F]+)$"#, description: "End of title shortcuts"),
            
            // Pattern 8: Tab-separated "Title\t⌘X"
            (regex: #"\t([⌘⇧⌥⌃A-Za-z0-9F+\s]+)"#, description: "Tab-separated shortcuts")
        ]
        
        for (index, pattern) in patterns.enumerated() {
            log("  Trying pattern \(index + 1): \(pattern.description)")
            
            do {
                let regex = try NSRegularExpression(pattern: pattern.regex, options: [.caseInsensitive])
                let matches = regex.matches(in: title, range: NSRange(title.startIndex..., in: title))
                
                for match in matches {
                    if let range = Range(match.range(at: 1), in: title) {
                        let captured = String(title[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                        log("    Found match: '\(captured)'")
                        
                        if let shortcut = parseShortcutString(captured) {
                            log("✅ Successfully parsed shortcut from title using pattern \(index + 1): \(shortcut.description)")
                            return shortcut
                        } else {
                            log("    Failed to parse as shortcut")
                        }
                    }
                }
            } catch {
                log("    Regex error: \(error)")
            }
        }
        
        log("❌ No shortcut patterns found in title")
        return nil
    }
    
    // Normalize shortcut character to handle different representations
    private func normalizeShortcutCharacter(_ character: String) -> String {
        // Handle common character variations
        let normalizations: [String: String] = [
            // Normalize ellipsis and quotes
            "…": ".", "–": "-", "—": "-",
            "\u{201C}": "\"", "\u{201D}": "\"", "\u{2018}": "'", "\u{2019}": "'",
            
            // Normalize some special characters to ASCII equivalents
            "≠": "=", "≤": "<", "≥": ">", "±": "+",
            
            // Handle function key variations
            "F1": "f1", "F2": "f2", "F3": "f3", "F4": "f4", "F5": "f5",
            "F6": "f6", "F7": "f7", "F8": "f8", "F9": "f9", "F10": "f10",
            "F11": "f11", "F12": "f12",
        ]
        
        return normalizations[character] ?? character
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
    
    // Parse modifier flags from integer using correct CGEventFlags bit positions
    private func parseModifierFlags(from value: Int) -> CGEventFlags {
        log("🔧 Parsing modifier flags from value: \(value) (binary: \(String(value, radix: 2)))")
        
        var flags: CGEventFlags = []
        
        // Use the correct bit positions for CGEventFlags as provided by user:
        // Command: 256 (1 << 8)
        // Shift: 131072 (1 << 17)
        // Option: 524288 (1 << 19)
        // Control: 262144 (1 << 18)
        
        let commandMask = 256      // 1 << 8
        let shiftMask = 131072     // 1 << 17
        let optionMask = 524288    // 1 << 19
        let controlMask = 262144   // 1 << 18
        
        if value & commandMask != 0 {
            log("  ✅ Command modifier found (bit 8)")
            flags.insert(.maskCommand)
        }
        if value & shiftMask != 0 {
            log("  ✅ Shift modifier found (bit 17)")
            flags.insert(.maskShift)
        }
        if value & optionMask != 0 {
            log("  ✅ Option modifier found (bit 19)")
            flags.insert(.maskAlternate)
        }
        if value & controlMask != 0 {
            log("  ✅ Control modifier found (bit 18)")
            flags.insert(.maskControl)
        }
        
        log("📋 Final parsed modifiers: \(formatModifiers(flags))")
        return flags
    }
    
    // Parse shortcut string like "cmd+s", "cmd+shift+n", "⌘C", "⇧⌘N" with robust fallbacks
    private func parseShortcutString(_ shortcutString: String) -> KeyboardShortcut? {
        let cleaned = shortcutString.trimmingCharacters(in: .whitespacesAndNewlines)
        log("Parsing shortcut string: '\(shortcutString)' -> cleaned: '\(cleaned)'")
        
        guard !cleaned.isEmpty else { 
            log("❌ Empty shortcut string after cleaning")
            return nil 
        }
        
        // Method 1: Parse Unicode symbol shortcut (e.g., "⌘C", "⇧⌘N")
        log("Trying parsing method 1: Unicode symbols")
        if let symbolShortcut = parseSymbolShortcut(cleaned) {
            log("✅ Successfully parsed as Unicode symbol shortcut: \(symbolShortcut.description)")
            return symbolShortcut
        }
        log("❌ Unicode symbol parsing failed")
        
        // Method 2: Parse text-based shortcut (e.g., "cmd+c", "shift+cmd+n")
        log("Trying parsing method 2: Text-based")
        if let textShortcut = parseTextShortcut(cleaned) {
            log("✅ Successfully parsed as text-based shortcut: \(textShortcut.description)")
            return textShortcut
        }
        log("❌ Text-based parsing failed")
        
        // Method 3: Parse with normalization
        log("Trying parsing method 3: With normalization")
        if let normalizedShortcut = parseNormalizedShortcut(cleaned) {
            log("✅ Successfully parsed with normalization: \(normalizedShortcut.description)")
            return normalizedShortcut
        }
        log("❌ Normalized parsing failed")
        
        // Method 4: Heuristic parsing as last resort
        log("Trying parsing method 4: Heuristic (last resort)")
        if let heuristicShortcut = parseShortcutHeuristically(cleaned) {
            log("✅ Successfully parsed heuristically: \(heuristicShortcut.description)")
            return heuristicShortcut
        }
        log("❌ Heuristic parsing failed")
        
        log("❌ All parsing methods failed for: '\(shortcutString)'")
        return nil
    }
    
    // Parse shortcuts with Unicode symbols like "⌘C", "⇧⌘N", "⌃⌥F"
    private func parseSymbolShortcut(_ shortcutString: String) -> KeyboardShortcut? {
        let normalized = shortcutString.trimmingCharacters(in: .whitespaces)
        
        var modifiers: CGEventFlags = []
        var character = ""
        
        // Extract modifiers and find the main character
        for char in normalized {
            switch char {
            case "⌘":  // Command
                modifiers.insert(.maskCommand)
            case "⇧":  // Shift
                modifiers.insert(.maskShift)
            case "⌥":  // Option/Alt
                modifiers.insert(.maskAlternate)
            case "⌃":  // Control
                modifiers.insert(.maskControl)
            default:
                // This should be the main character
                if character.isEmpty {
                    character = String(char)
                } else {
                    // Multiple non-modifier characters found, invalid shortcut
                    return nil
                }
            }
        }
        
        guard !character.isEmpty,
              let keyCode = characterToKeyCode(character) else {
            return nil
        }
        
        return KeyboardShortcut(character: character, modifiers: modifiers, keyCode: keyCode)
    }
    
    // Parse text-based shortcuts like "cmd+s", "shift+cmd+n"
    private func parseTextShortcut(_ shortcutString: String) -> KeyboardShortcut? {
        let components = shortcutString.lowercased().components(separatedBy: "+")
        
        guard !components.isEmpty else { return nil }
        
        var modifiers: CGEventFlags = []
        var character = ""
        
        for component in components {
            switch component.trimmingCharacters(in: .whitespaces) {
            case "cmd", "command", "⌘":
                modifiers.insert(.maskCommand)
            case "shift", "⇧":
                modifiers.insert(.maskShift)
            case "alt", "option", "⌥":
                modifiers.insert(.maskAlternate)
            case "ctrl", "control", "⌃":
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
    
    // Parse shortcut with normalization for different formats
    private func parseNormalizedShortcut(_ shortcutString: String) -> KeyboardShortcut? {
        // Normalize different separator styles and formats
        let normalizations = [
            (from: " + ", to: "+"),
            (from: "  ", to: " "),
            (from: "\t", to: " "),
            (from: "command", to: "cmd"),
            (from: "option", to: "alt"),
            (from: "control", to: "ctrl"),
            (from: "⌘", to: "cmd"),
            (from: "⇧", to: "shift"),
            (from: "⌥", to: "alt"),
            (from: "⌃", to: "ctrl"),
            (from: " ", to: "+"), // Space-separated to plus-separated
        ]
        
        var normalized = shortcutString.lowercased()
        for (from, to) in normalizations {
            normalized = normalized.replacingOccurrences(of: from, with: to)
        }
        
        // Try parsing the normalized string
        return parseTextShortcut(normalized)
    }
    
    // Heuristic parsing as last resort for unusual formats
    private func parseShortcutHeuristically(_ shortcutString: String) -> KeyboardShortcut? {
        // Extract any recognizable modifiers and characters using pattern matching
        var modifiers: CGEventFlags = []
        var possibleCharacters: [String] = []
        
        let lowercased = shortcutString.lowercased()
        
        // Look for modifier keywords anywhere in the string
        if lowercased.contains("cmd") || lowercased.contains("command") || lowercased.contains("⌘") {
            modifiers.insert(.maskCommand)
        }
        if lowercased.contains("shift") || lowercased.contains("⇧") {
            modifiers.insert(.maskShift)
        }
        if lowercased.contains("alt") || lowercased.contains("option") || lowercased.contains("⌥") {
            modifiers.insert(.maskAlternate)
        }
        if lowercased.contains("ctrl") || lowercased.contains("control") || lowercased.contains("⌃") {
            modifiers.insert(.maskControl)
        }
        
        // Extract potential key characters
        let patterns = [
            #"[a-z]"#,          // Single letters
            #"\d"#,             // Single digits
            #"f\d+"#,           // Function keys
            #"space|enter|tab|escape|delete|backspace"#  // Special keys
        ]
        
        for pattern in patterns {
            let regex = try! NSRegularExpression(pattern: pattern, options: .caseInsensitive)
            let matches = regex.matches(in: shortcutString, range: NSRange(shortcutString.startIndex..., in: shortcutString))
            
            for match in matches {
                if let range = Range(match.range, in: shortcutString) {
                    let matchedString = String(shortcutString[range])
                    if characterToKeyCode(matchedString.lowercased()) != nil {
                        possibleCharacters.append(matchedString.lowercased())
                    }
                }
            }
        }
        
        // Use the first valid character found
        guard let character = possibleCharacters.first,
              let keyCode = characterToKeyCode(character) else {
            return nil
        }
        
        // Default to Command if no modifiers found but we have a character
        if modifiers.isEmpty {
            modifiers = .maskCommand
        }
        
        return KeyboardShortcut(character: character, modifiers: modifiers, keyCode: keyCode)
    }
    
    // Convert character to CGKeyCode with comprehensive mapping
    private func characterToKeyCode(_ character: String) -> CGKeyCode? {
        let char = character.lowercased()
        log("Converting character to keycode: '\(character)' -> lowercased: '\(char)'")
        
        // Try primary character map first
        if let keyCode = primaryCharacterMap[char] {
            log("✅ Found in primary character map: \(keyCode)")
            return keyCode
        }
        log("❌ Not found in primary character map")
        
        // Try special characters and symbols
        if let keyCode = specialCharacterMap[char] {
            log("✅ Found in special character map: \(keyCode)")
            return keyCode
        }
        log("❌ Not found in special character map")
        
        // Try uppercase variants
        if let keyCode = primaryCharacterMap[character.uppercased().lowercased()] {
            log("✅ Found uppercase variant in primary map: \(keyCode)")
            return keyCode
        }
        log("❌ Uppercase variant not found")
        
        // For single characters, try direct Unicode mapping
        if character.count == 1 {
            if let keyCode = unicodeCharacterToKeyCode(character) {
                log("✅ Found via Unicode mapping: \(keyCode)")
                return keyCode
            }
            log("❌ Unicode mapping failed")
        } else {
            log("❌ Multi-character string, skipping Unicode mapping")
        }
        
        log("❌ All character-to-keycode methods failed for: '\(character)'")
        return nil
    }
    
    // Primary character mappings (letters, numbers, common keys)
    private var primaryCharacterMap: [String: CGKeyCode] {
        return [
            // Letters
            "a": 0, "b": 11, "c": 8, "d": 2, "e": 14, "f": 3, "g": 5, "h": 4, "i": 34,
            "j": 38, "k": 40, "l": 37, "m": 46, "n": 45, "o": 31, "p": 35, "q": 12,
            "r": 15, "s": 1, "t": 17, "u": 32, "v": 9, "w": 13, "x": 7, "y": 16, "z": 6,
            
            // Numbers
            "0": 29, "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26,
            "8": 28, "9": 25,
            
            // Common punctuation
            ",": 43, ".": 47, ";": 41, "'": 39, "[": 33, "]": 30, "\\": 42,
            "-": 27, "=": 24, "`": 50, "/": 44,
            
            // Special keys
            " ": 49, "space": 49, "return": 36, "enter": 36, "tab": 48, "escape": 53,
            "delete": 51, "backspace": 51, "esc": 53,
            
            // Function keys
            "f1": 122, "f2": 120, "f3": 99, "f4": 118, "f5": 96, "f6": 97, "f7": 98,
            "f8": 100, "f9": 101, "f10": 109, "f11": 103, "f12": 111,
            "f13": 105, "f14": 107, "f15": 113, "f16": 106, "f17": 64, "f18": 79, "f19": 80,
            
            // Arrow keys
            "left": 123, "right": 124, "down": 125, "up": 126,
            "←": 123, "→": 124, "↓": 125, "↑": 126,
        ]
    }
    
    // Extended special character mappings
    private var specialCharacterMap: [String: CGKeyCode] {
        return [
            // Shifted number row symbols
            "!": 18, "@": 19, "#": 20, "$": 21, "%": 23, "^": 22, "&": 26,
            "*": 28, "(": 25, ")": 29,
            
            // Shifted punctuation
            ":": 41, "\"": 39, "{": 33, "}": 30, "|": 42, "_": 27, "+": 24, "~": 50, "?": 44, "<": 43, ">": 47,
            
            // Extended punctuation and symbols
            "§": 10, "±": 24, "≠": 24, "∞": 23, "°": 23, "…": 47, "–": 27, "—": 27,
            "÷": 44, "≤": 43, "≥": 47, "≈": 7, "√": 9, "∫": 11,
            
            // Mathematical symbols
            "π": 35, "∆": 2, "Ω": 32, "µ": 46, "Σ": 13, "∏": 35, "∂": 2,
            
            // Currency symbols
            "¢": 8, "£": 3, "¥": 16, "€": 14, "¤": 21,
            
            // Quotation marks
            "\u{201C}": 39, "\u{201D}": 39, "\u{2018}": 39, "\u{2019}": 39, "«": 33, "»": 30,
            
            // Diacritical marks (common ones)
            "á": 0, "à": 0, "â": 0, "ä": 0, "ã": 0, "å": 0, "æ": 39,
            "é": 14, "è": 14, "ê": 14, "ë": 14,
            "í": 34, "ì": 34, "î": 34, "ï": 34,
            "ó": 31, "ò": 31, "ô": 31, "ö": 31, "õ": 31, "ø": 41,
            "ú": 32, "ù": 32, "û": 32, "ü": 32,
            "ç": 8, "ñ": 45, "ß": 1,
            
            // Special navigation keys
            "pageup": 116, "pagedown": 121, "home": 115, "end": 119,
            "insert": 114, "help": 114, "forwarddelete": 117, "clear": 71,
            "numlock": 71,
            
            // Numeric keypad
            "kp0": 82, "kp1": 83, "kp2": 84, "kp3": 85, "kp4": 86,
            "kp5": 87, "kp6": 88, "kp7": 89, "kp8": 91, "kp9": 92,
            "kp.": 65, "kp*": 67, "kp+": 69, "kp-": 78, "kp/": 75, "kp=": 81, "kpenter": 76,
            
            // Media keys
            "volumeup": 72, "volumedown": 73, "mute": 74,
            "brightnessup": 144, "brightnessdown": 145,
            "play": 16, "pause": 16, "next": 17, "previous": 15,
        ]
    }
    
    // Unicode character to keycode mapping for international characters
    private func unicodeCharacterToKeyCode(_ character: String) -> CGKeyCode? {
        // Handle common Unicode ranges
        guard let scalar = character.unicodeScalars.first else { return nil }
        
        switch scalar.value {
        // Basic Latin (already handled above)
        case 0x0020...0x007F:
            return nil // Let primary mapping handle this
            
        // Latin-1 Supplement common characters
        case 0x00A0: return 49  // Non-breaking space -> space
        case 0x00A1: return 18  // ¡ -> 1 key
        case 0x00BF: return 44  // ¿ -> / key
            
        // Common European characters
        case 0x0100...0x017F:
            // Extended Latin - map to base character
            let baseChar = character.folding(options: .diacriticInsensitive, locale: nil).lowercased()
            return primaryCharacterMap[baseChar]
            
        default:
            return nil
        }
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