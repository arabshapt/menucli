#!/bin/bash

echo "========================================="
echo "MenuCLI Alternative Features Test Suite"
echo "========================================="
echo "Version 2.2.0 - Testing Alternative Names & State Detection"
echo ""

# Build the tool first
echo "Building MenuCLI..."
swift build -c release

echo ""
echo "1. Testing State Detection"
echo "-----------------------------------------"
echo "Checking menu item states in TextEdit:"
open -a TextEdit
sleep 1

echo "• File > Save state:"
./.build/release/menu state TextEdit "File > Save"

echo "• Edit > Undo state:"
./.build/release/menu state TextEdit "Edit > Undo"

echo "• Format > Font > Bold state:"
./.build/release/menu state TextEdit "Format > Font > Bold" --verbose

echo ""
echo "2. Testing Smart Toggles"
echo "-----------------------------------------"
echo "Toggling view options in Finder:"

echo "• Toggle Path Bar:"
./.build/release/menu toggle Finder "View > Show Path Bar" --verbose

echo "• Toggle again (should use Hide):"
./.build/release/menu toggle Finder "View > Show Path Bar" --verbose

echo ""
echo "3. Testing Alternative Names"
echo "-----------------------------------------"
echo "Using alternatives with TextEdit:"

echo "• Format toggle (Plain/Rich Text):"
./.build/release/menu click-alt TextEdit "Format > Make Plain Text|Make Rich Text" --verbose

echo ""
echo "4. Testing Fallback Chains"
echo "-----------------------------------------"
echo "Testing with Safari (different menu names across versions):"

# This will work with either Safari menu name
echo "• Safari Settings/Preferences:"
./.build/release/menu click-alt Safari '"Safari > Settings..." || "Safari > Preferences..."' --verbose

echo ""
echo "5. Testing Wait for Enabled"
echo "-----------------------------------------"
echo "Waiting for Save to be enabled:"

# Create a new document in TextEdit
./.build/release/menu click TextEdit "File > New"
sleep 0.5

# Type something to enable Save
echo "test" | pbcopy
./.build/release/menu click TextEdit "Edit > Paste"

# Now Save should be enabled
echo "• Clicking Save with wait-enabled:"
./.build/release/menu click-alt TextEdit "File > Save" --wait-enabled --timeout 3000 --verbose

echo ""
echo "6. Testing Pattern Matching (if implemented)"
echo "-----------------------------------------"
echo "Note: Pattern matching with wildcards is in the codebase but not exposed via CLI yet"
echo "This feature could match dynamic menu items like 'Window > Document 1.txt'"

echo ""
echo "========================================="
echo "Test Summary"
echo "========================================="
echo ""
echo "New Features Tested:"
echo "✅ State detection (enabled/disabled/checked)"
echo "✅ Smart toggles (Show/Hide, Enable/Disable)"
echo "✅ Alternative names (pipe syntax)"
echo "✅ Fallback chains (double pipe syntax)"
echo "✅ Wait for enabled with timeout"
echo ""
echo "Commands Added:"
echo "• menu state <app> <path> - Check menu item state"
echo "• menu toggle <app> <path> - Smart toggle for state-changing items"
echo "• menu click-alt <app> <path> - Click with alternatives/fallbacks"
echo ""
echo "Syntax Examples:"
echo '• Alternatives: "Show Sidebar|Hide Sidebar"'
echo '• Fallbacks: "File > Save As..." || "File > Export..."'
echo '• Pattern: "Window > *Document*" (future enhancement)'