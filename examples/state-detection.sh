#!/bin/bash
#
# State Detection Examples
# Demonstrates how to check menu item states before performing actions
#

# Build the tool if needed
if [ ! -f "../.build/release/menu" ]; then
    echo "Building MenuCLI..."
    cd .. && swift build -c release && cd examples
fi

MENU="../.build/release/menu"

echo "================================"
echo "State Detection Examples"
echo "================================"
echo ""

# Example 1: Check if Save is enabled
echo "1. Check if Save is enabled in TextEdit:"
open -a TextEdit
sleep 1

STATE=$($MENU state TextEdit "File > Save")
echo "   File > Save state: $STATE"

if [[ "$STATE" == *"enabled"* ]]; then
    echo "   ✅ Save is enabled - document has unsaved changes"
else
    echo "   ⚠️ Save is disabled - no changes to save"
fi
echo ""

# Example 2: Check if menu item is checked
echo "2. Check if Path Bar is shown in Finder:"
STATE=$($MENU state Finder "View > Show Path Bar")
echo "   View > Show Path Bar state: $STATE"

if [[ "$STATE" == *"checked"* ]]; then
    echo "   ✅ Path Bar is currently visible"
else
    echo "   ⚠️ Path Bar is hidden"
fi
echo ""

# Example 3: Verbose state information
echo "3. Get detailed state information:"
echo "   Running: menu state Safari 'File > New Window' --verbose"
$MENU state Safari "File > New Window" --verbose
echo ""

# Example 4: Conditional actions based on state
echo "4. Only perform action if enabled:"
echo "   Checking Undo availability in TextEdit..."

# Type something to enable Undo
echo "test" | pbcopy
$MENU click TextEdit "Edit > Paste" 2>/dev/null

STATE=$($MENU state TextEdit "Edit > Undo")
if [[ "$STATE" == *"enabled"* ]]; then
    echo "   ✅ Undo is available - performing undo"
    $MENU click TextEdit "Edit > Undo"
else
    echo "   ⚠️ Nothing to undo"
fi
echo ""

# Example 5: Check for keyboard shortcuts
echo "5. Check if menu item has keyboard shortcut:"
STATE=$($MENU state Safari "File > New Tab" --verbose 2>/dev/null || echo "")
if [[ "$STATE" == *"shortcut"* ]]; then
    echo "   File > New Tab has a keyboard shortcut"
    echo "   Full state: $STATE"
else
    echo "   No keyboard shortcut detected"
fi
echo ""

# Example 6: Check for submenus
echo "6. Check if menu item has submenu:"
STATE=$($MENU state TextEdit "Format > Font" --verbose 2>/dev/null || echo "")
if [[ "$STATE" == *"has submenu"* ]]; then
    echo "   ✅ Format > Font has a submenu"
else
    echo "   No submenu detected"
fi
echo ""

echo "================================"
echo "State Properties Detected:"
echo "================================"
echo "• enabled/disabled - Can the item be clicked?"
echo "• checked - Is the item currently selected?"
echo "• has submenu - Does it open a submenu?"
echo "• shortcut - Keyboard shortcut if available"
echo ""
echo "Use --verbose for detailed information"