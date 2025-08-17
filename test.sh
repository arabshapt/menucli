#!/bin/bash

# Test script for MenuCLI
# This script demonstrates the basic functionality of the menu tool

echo "MenuCLI Test Script"
echo "==================="
echo ""

# Path to the built executable
MENU_TOOL="./.build/release/menu"

# Check if the tool is built
if [ ! -f "$MENU_TOOL" ]; then
    echo "❌ Menu tool not found. Please run ./build.sh first"
    exit 1
fi

echo "Testing with Finder (should always be running)..."
echo ""

# Test 1: List menu items
echo "1. Listing Finder menu items:"
echo "------------------------------"
$MENU_TOOL list Finder
echo ""

# Test 2: Check if a menu item exists
echo "2. Checking if 'File > New Finder Window' exists:"
echo "---------------------------------------------------"
$MENU_TOOL check Finder "File > New Finder Window"
echo ""

# Test 3: List with recursive option
echo "3. Listing File menu recursively:"
echo "----------------------------------"
$MENU_TOOL list Finder --recursive | head -20
echo "(truncated for brevity)"
echo ""

# Test 4: Check non-existent menu
echo "4. Checking non-existent menu item:"
echo "------------------------------------"
$MENU_TOOL check Finder "File > Nonexistent Item" || echo "   (Expected to fail)"
echo ""

# Test 5: Display help
echo "5. Displaying help:"
echo "-------------------"
$MENU_TOOL --help
echo ""

echo "==================="
echo "Test Complete!"
echo ""
echo "Note: To test clicking functionality, run:"
echo "  $MENU_TOOL click Finder \"File > New Finder Window\""
echo ""
echo "Remember to grant accessibility permissions if prompted!"