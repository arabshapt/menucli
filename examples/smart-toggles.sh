#!/bin/bash
#
# Smart Toggle Examples
# Demonstrates automatic handling of toggle menu items
#

# Build the tool if needed
if [ ! -f "../.build/release/menu" ]; then
    echo "Building MenuCLI..."
    cd .. && swift build -c release && cd examples
fi

MENU="../.build/release/menu"

echo "================================"
echo "Smart Toggle Examples"
echo "================================"
echo ""

# Example 1: Toggle Path Bar in Finder
echo "1. Toggle Path Bar in Finder (Show/Hide):"
echo "   First toggle:"
$MENU toggle Finder "View > Show Path Bar" --verbose
sleep 1
echo "   Second toggle (should use opposite state):"
$MENU toggle Finder "View > Show Path Bar" --verbose
echo ""

# Example 2: Toggle Status Bar in Safari
echo "2. Toggle Status Bar in Safari:"
$MENU toggle Safari "View > Show Status Bar" --verbose
echo "   (Status bar state toggled)"
echo ""

# Example 3: Toggle with different patterns
echo "3. Supported toggle patterns:"
echo ""
echo "   Show/Hide patterns:"
echo "   • View > Show Sidebar ↔ View > Hide Sidebar"
echo "   • View > Show Path Bar ↔ View > Hide Path Bar"
echo ""
echo "   Enable/Disable patterns:"
echo "   • Developer > Enable Developer Mode ↔ Disable Developer Mode"
echo ""
echo "   Start/Stop patterns:"
echo "   • Debug > Start Debugging ↔ Stop Debugging"
echo ""
echo "   Other patterns:"
echo "   • Mute/Unmute Audio"
echo "   • Play/Pause"
echo "   • Connect/Disconnect"
echo "   • Lock/Unlock"
echo "   • Maximize/Minimize"
echo "   • Expand/Collapse"
echo ""

# Example 4: Smart toggle in a script
echo "4. Using toggle in automation script:"
cat << 'EOF'
#!/bin/bash
# Toggle multiple view options

APPS=("Finder" "Safari")
TOGGLES=("View > Show Path Bar" "View > Show Status Bar")

for i in ${!APPS[@]}; do
    APP=${APPS[$i]}
    TOGGLE=${TOGGLES[$i]}
    
    echo "Toggling $TOGGLE in $APP..."
    menu toggle "$APP" "$TOGGLE"
done
EOF
echo ""

# Example 5: Toggle with state check
echo "5. Check state before and after toggle:"
echo "   Before toggle:"
STATE_BEFORE=$($MENU state Finder "View > Show Path Bar")
echo "   Path Bar state: $STATE_BEFORE"

echo "   Performing toggle..."
$MENU toggle Finder "View > Show Path Bar"

echo "   After toggle:"
STATE_AFTER=$($MENU state Finder "View > Show Path Bar")
echo "   Path Bar state: $STATE_AFTER"
echo ""

# Example 6: Fallback to click-alt if toggle doesn't detect pattern
echo "6. Non-standard toggle (falls back to regular click):"
echo "   For non-standard toggles, use click-alt:"
echo '   menu click-alt App "Custom > Option On|Option Off"'
echo ""

echo "================================"
echo "How Smart Toggle Works:"
echo "================================"
echo "1. Detects if menu item follows toggle pattern"
echo "2. Checks current state (Show vs Hide)"
echo "3. Automatically uses opposite action"
echo "4. Falls back to regular click if not a toggle"
echo ""
echo "Benefits:"
echo "• No need to check current state"
echo "• Works regardless of initial state"
echo "• Handles all common toggle patterns"
echo "• Simplifies automation scripts"