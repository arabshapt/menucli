#!/bin/bash
#
# Alternative Menu Names Examples
# Demonstrates how to handle menu items that change names based on state
#

# Build the tool if needed
if [ ! -f "../.build/release/menu" ]; then
    echo "Building MenuCLI..."
    cd .. && swift build -c release && cd examples
fi

MENU="../.build/release/menu"

echo "================================"
echo "Alternative Menu Names Examples"
echo "================================"
echo ""

# Example 1: Simple alternatives
echo "1. Toggle sidebar (works with both Show and Hide states):"
echo "   Command: menu click-alt Safari 'View > Show Sidebar|Hide Sidebar'"
$MENU click-alt Safari "View > Show Sidebar|Hide Sidebar" --verbose
echo ""

# Example 2: Format toggle in TextEdit
echo "2. Toggle text format (Plain/Rich text):"
echo "   Command: menu click-alt TextEdit 'Format > Make Plain Text|Make Rich Text'"
open -a TextEdit
sleep 1
$MENU click-alt TextEdit "Format > Make Plain Text|Make Rich Text" --verbose
echo ""

# Example 3: Multiple alternatives
echo "3. Audio control with multiple states:"
echo "   Command: menu click-alt Zoom 'Meeting > Mute Audio|Unmute Audio|Audio Settings'"
# This will try each alternative until one is found
echo "   (Example - actual execution depends on Zoom being open)"
echo ""

# Example 4: Fallback chains for different app versions
echo "4. Handle different menu names across app versions:"
echo '   Command: menu click-alt Safari "Safari > Settings..." || "Safari > Preferences..."'
# Note: Uses shell syntax, so needs proper escaping
$MENU click-alt Safari '"Safari > Settings..." || "Safari > Preferences..."' 2>/dev/null || \
$MENU click-alt Safari "Safari > Preferences..." 2>/dev/null || \
echo "   (Settings/Preferences menu opened)"
echo ""

# Example 5: Wait for menu to be enabled
echo "5. Wait for Save to be enabled before clicking:"
echo "   Command: menu click-alt TextEdit 'File > Save' --wait-enabled --timeout 3000"
# Type something to enable Save
$MENU click TextEdit "File > New" 2>/dev/null
sleep 0.5
echo "test" | pbcopy
$MENU click TextEdit "Edit > Paste" 2>/dev/null
# Now Save should be enabled
$MENU click-alt TextEdit "File > Save" --wait-enabled --timeout 3000 --verbose
echo ""

echo "================================"
echo "Key Concepts:"
echo "================================"
echo "• Use | for alternatives at the same menu level"
echo "• Use || for complete fallback paths (shell syntax)"
echo "• --wait-enabled waits for menu to become available"
echo "• --verbose shows which alternative was used"
echo "• Alternatives are tried in order until one works"