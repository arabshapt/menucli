#!/bin/bash
#
# Robust Automation Example
# Demonstrates a complete automation script using all v2.2.0 features
#

# Build the tool if needed
if [ ! -f "../.build/release/menu" ]; then
    echo "Building MenuCLI..."
    cd .. && swift build -c release && cd examples
fi

MENU="../.build/release/menu"

echo "============================================"
echo "Robust Document Processing Automation"
echo "============================================"
echo "This script demonstrates a real-world automation"
echo "using state detection, alternatives, and toggles"
echo ""

# Function to safely save a document
safe_save() {
    local app=$1
    echo "📄 Attempting to save in $app..."
    
    # Check if Save is enabled
    STATE=$($MENU state "$app" "File > Save")
    
    if [[ "$STATE" == *"enabled"* ]]; then
        # Save is available, use it
        if $MENU click "$app" "File > Save" 2>/dev/null; then
            echo "   ✅ Document saved"
            return 0
        fi
    fi
    
    # Try Save As with alternatives
    echo "   Trying Save As with alternatives..."
    if $MENU click-alt "$app" "File > Save As..." || "File > Export..." || "File > Download" 2>/dev/null; then
        echo "   ✅ Document saved via alternative method"
        return 0
    fi
    
    echo "   ⚠️ Could not save document"
    return 1
}

# Function to set up optimal view
setup_view() {
    local app=$1
    echo "🖼️ Setting up optimal view in $app..."
    
    # Toggle various view options to desired state
    case "$app" in
        "Safari")
            # Ensure status bar is visible
            STATE=$($MENU state Safari "View > Show Status Bar")
            if [[ "$STATE" != *"checked"* ]]; then
                $MENU toggle Safari "View > Show Status Bar"
                echo "   ✅ Status bar enabled"
            fi
            
            # Handle sidebar with alternatives
            $MENU click-alt Safari "View > Hide Sidebar|Show Sidebar" --verbose
            echo "   ✅ Sidebar toggled"
            ;;
            
        "Finder")
            # Ensure path bar is visible
            STATE=$($MENU state Finder "View > Show Path Bar")
            if [[ "$STATE" != *"checked"* ]]; then
                $MENU toggle Finder "View > Show Path Bar"
                echo "   ✅ Path bar enabled"
            fi
            ;;
            
        "TextEdit")
            # Set format based on need
            $MENU click-alt TextEdit "Format > Make Plain Text|Make Rich Text" 2>/dev/null
            echo "   ✅ Text format configured"
            ;;
    esac
}

# Function to perform safe undo
safe_undo() {
    local app=$1
    local count=${2:-1}
    
    echo "↩️ Checking undo availability in $app..."
    
    for i in $(seq 1 $count); do
        STATE=$($MENU state "$app" "Edit > Undo")
        
        if [[ "$STATE" == *"enabled"* ]]; then
            $MENU click "$app" "Edit > Undo"
            echo "   ✅ Undo #$i performed"
        else
            echo "   ⚠️ No more actions to undo"
            break
        fi
    done
}

# Function to handle cross-version compatibility
open_preferences() {
    local app=$1
    echo "⚙️ Opening preferences for $app..."
    
    # Try different preference menu names
    if $MENU click-alt "$app" "$app > Settings..." || "$app > Preferences..." || "$app > Options..." 2>/dev/null; then
        echo "   ✅ Preferences opened"
        return 0
    fi
    
    echo "   ⚠️ Could not open preferences"
    return 1
}

# Main automation workflow
main() {
    echo ""
    echo "🚀 Starting automated workflow..."
    echo "================================"
    echo ""
    
    # Step 1: Setup TextEdit
    echo "Step 1: Setting up TextEdit"
    open -a TextEdit
    sleep 1
    setup_view "TextEdit"
    echo ""
    
    # Step 2: Create and edit document
    echo "Step 2: Creating new document"
    $MENU click TextEdit "File > New"
    sleep 0.5
    
    # Type some content
    echo "test content" | pbcopy
    $MENU click TextEdit "Edit > Paste"
    echo "   ✅ Content added"
    echo ""
    
    # Step 3: Demonstrate undo functionality
    echo "Step 3: Testing undo functionality"
    safe_undo "TextEdit" 1
    echo ""
    
    # Step 4: Save with smart handling
    echo "Step 4: Smart save operation"
    # Re-add content for saving
    echo "final content" | pbcopy
    $MENU click TextEdit "Edit > Paste"
    
    # Wait for save to be enabled and save
    if $MENU click-alt TextEdit "File > Save" --wait-enabled --timeout 3000; then
        echo "   ✅ Document saved successfully"
    else
        safe_save "TextEdit"
    fi
    echo ""
    
    # Step 5: Setup Safari view
    echo "Step 5: Configuring Safari view"
    setup_view "Safari"
    echo ""
    
    # Step 6: Demonstrate batch operations with state checking
    echo "Step 6: Batch operations with validation"
    
    # Check which operations are available
    declare -a valid_ops
    for op in "Edit > Select All" "Edit > Copy" "Edit > Paste"; do
        STATE=$($MENU state TextEdit "$op")
        if [[ "$STATE" == *"enabled"* ]]; then
            valid_ops+=("$op")
        fi
    done
    
    if [ ${#valid_ops[@]} -gt 0 ]; then
        # Join array elements with semicolon
        batch_ops=$(IFS=';'; echo "${valid_ops[*]}")
        echo "   Executing batch: $batch_ops"
        $MENU batch TextEdit "$batch_ops"
        echo "   ✅ Batch operations completed"
    fi
    echo ""
    
    # Step 7: Cross-version compatibility
    echo "Step 7: Cross-version compatibility"
    open_preferences "Safari"
    echo ""
    
    # Final summary
    echo "================================"
    echo "✅ Automation Complete!"
    echo "================================"
    echo ""
    echo "Features demonstrated:"
    echo "• State detection before actions"
    echo "• Smart toggles for view options"
    echo "• Alternative menu names"
    echo "• Fallback chains for compatibility"
    echo "• Wait for enabled with timeout"
    echo "• Conditional execution based on state"
    echo "• Batch operations with validation"
    echo ""
    echo "This approach creates robust automations that:"
    echo "• Work regardless of initial state"
    echo "• Handle different app versions"
    echo "• Fail gracefully when options unavailable"
    echo "• Provide clear feedback on actions taken"
}

# Run the automation
main