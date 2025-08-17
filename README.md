# MenuCLI 🖱️

[![Swift Version](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS%2010.15+-blue.svg)](https://developer.apple.com/macos/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/yourusername/menucli)](https://github.com/yourusername/menucli/releases)

A powerful command-line tool for macOS that enables programmatic interaction with application menu items. Automate menu clicks, check menu item existence, and integrate menu actions into your shell scripts and workflows.

Perfect for automation scripts, CI/CD pipelines, and power users who want to control macOS applications from the terminal without visual interruption.

## ✨ Features

- 🔍 **List & Discover** - Enumerate all menu items for any running application
- 🖱️ **Click & Execute** - Programmatically trigger menu items from command line
- ✅ **Check & Validate** - Verify menu item existence before attempting actions
- 🌳 **Nested Navigation** - Traverse complex menu hierarchies with simple syntax
- 🔇 **Silent Execution** - Non-visual mode for background automation (`--no-visual`)
- 🔤 **Smart Typography** - Automatic handling of ellipsis (`...` → `…`) and other characters
- ⚡ **Multiple Methods** - Various execution strategies (pick, keyboard shortcuts, selectors)
- 🏗️ **Modern App Support** - Works with Electron, SwiftUI, and traditional AppKit applications

## 📋 Table of Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [Usage](#usage)
- [Examples](#examples)
- [Advanced Features](#advanced-features)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)

## 🚀 Installation

### Option 1: Build from Source

```bash
git clone https://github.com/yourusername/menucli.git
cd menucli
./build.sh
sudo cp .build/release/menu /usr/local/bin/
```

### Option 2: Direct Download

Download the latest release from [GitHub Releases](https://github.com/yourusername/menucli/releases) and place it in your PATH.

### 🔐 Grant Accessibility Permissions

MenuCLI requires accessibility permissions to interact with application menus:

1. **System Preferences** → **Security & Privacy** → **Privacy** → **Accessibility**
2. Click the **🔒** to make changes
3. Add **Terminal** (or your terminal app) to the allowed applications
4. Restart your terminal

## ⚡ Quick Start

```bash
# List all menu items in Safari
menu list Safari --recursive

# Click a menu item
menu click Safari "File > New Window"

# Silent execution (no visual menus)
menu click Safari "File > New Window" --no-visual

# Check if menu item exists (for scripting)
menu check Safari "File > New Window" --quiet && echo "Menu exists!"
```

## 📖 Usage

### List Menu Items

```bash
# List top-level menu items
menu list Safari

# List all items recursively (including submenus)
menu list Safari --recursive

# Find specific menu structure
menu list "IntelliJ IDEA" --recursive | grep -i "run"
```

### Click Menu Items

```bash
# Basic menu clicking
menu click Safari "File > New Window"
menu click Finder "View > Show Path Bar" 
menu click "Visual Studio Code" "Code > Preferences > Settings"

# Non-visual execution (recommended for automation)
menu click Safari "File > New Window" --no-visual
menu click "IntelliJ IDEA" "Run > Edit Configurations..." --no-visual

# With verbose output for debugging
menu click Safari "History > Clear History..." --verbose

# Try all execution methods until one succeeds
menu click Safari "File > New Window" --try-all
```

### Check Menu Items

```bash
# Check if menu item exists
menu check Safari "File > New Window"

# Quiet mode (exit code only - perfect for scripts)
menu check Safari "File > New Window" --quiet

# With verbose debugging
menu check "IntelliJ IDEA" "Run > Manage Targets..." --verbose
```

## 🎯 Examples

### Automation Script

```bash
#!/bin/bash
# automated-safari-session.sh

APP="Safari"

# Check if Safari is running and has New Window option
if menu check "$APP" "File > New Window" --quiet; then
    echo "🚀 Opening new Safari window..."
    menu click "$APP" "File > New Window" --no-visual
    
    # Wait a moment then open preferences
    sleep 1
    if menu check "$APP" "Safari > Preferences..." --quiet; then
        echo "⚙️ Opening Safari preferences..."
        menu click "$APP" "Safari > Preferences..." --no-visual
    fi
else
    echo "❌ Safari not running or menu unavailable"
    exit 1
fi
```

### Conditional Dark Mode Toggle

```bash
#!/bin/bash
# toggle-dark-mode.sh

APP="System Preferences"
MENU_PATH="View > Dark Mode"

if menu check "$APP" "$MENU_PATH" --quiet; then
    menu click "$APP" "$MENU_PATH" --no-visual
    echo "🌙 Dark mode toggled"
else
    echo "🌅 Dark mode option not available"
fi
```

### Bulk Application Setup

```bash
#!/bin/bash
# setup-dev-environment.sh

APPS=(
    "Visual Studio Code:Code > Preferences > Settings"
    "IntelliJ IDEA:IntelliJ IDEA > Preferences..."
    "Docker Desktop:Docker Desktop > Settings"
)

for app_menu in "${APPS[@]}"; do
    IFS=':' read -r app menu <<< "$app_menu"
    
    if menu check "$app" "$menu" --quiet; then
        echo "📱 Configuring $app..."
        menu click "$app" "$menu" --no-visual
        sleep 2  # Allow time for settings to open
    else
        echo "⚠️ $app not available"
    fi
done
```

## 🔧 Advanced Features

### Menu Path Syntax

MenuCLI uses `>` to separate menu levels:

- `"File > Save"` - Click Save in File menu
- `"Edit > Find > Find and Replace..."` - Navigate nested menus
- `"View > Show > Hidden Files"` - Deep menu navigation

### Typography Handling

The tool automatically handles macOS typography:

- `...` → `…` (ellipsis conversion)
- `'` → `'` (smart quotes)
- `--` → `—` (em dash)

### Execution Methods

```bash
# Specific execution method
menu click Safari "File > New Window" --method pick
menu click Safari "File > New Window" --method keyboard
menu click Safari "File > New Window" --method selector

# Try all methods until one works
menu click Safari "File > New Window" --try-all
```

### Debugging and Diagnostics

```bash
# Verbose output shows detailed execution flow
menu click Safari "File > New Window" --verbose

# Diagnose all execution methods for a menu item
menu diagnose Safari "File > New Window"
```

## 🔍 Exit Codes

MenuCLI follows standard Unix exit codes:

- `0` - Success
- `1` - Failure (menu not found, app not running, no permissions)

Perfect for shell scripting:

```bash
if menu check Safari "File > New Window" --quiet; then
    echo "Menu available"
else
    echo "Menu not available" >&2
    exit 1
fi
```

## 🚨 Troubleshooting

### Permission Issues

**"This tool requires accessibility permissions"**
- Grant accessibility permissions in System Preferences
- Ensure your terminal app is in the allowed list
- Restart terminal after granting permissions

### Application Detection

**"Application not found or not running"**
- Verify the application is actually running
- Use exact application name as shown in menu bar
- Try `menu list` without arguments to see available apps

### Menu Item Location

**"Menu item not found"**
- Use `menu list AppName --recursive` to explore menu structure
- Check capitalization and spacing (case-sensitive)
- Verify menu item is enabled (disabled items may not be accessible)
- Remember: `...` automatically converts to `…`

### Performance

For better performance in automation scripts:
- Use `--no-visual` flag to avoid menu animations
- Use `--quiet` flag for cleaner script output
- Cache menu existence checks when possible

## 📱 Compatibility

### macOS Versions
- ✅ macOS 15.0+ (Sequoia)
- ✅ macOS 14.0+ (Sonoma)  
- ✅ macOS 13.0+ (Ventura)
- ✅ macOS 12.0+ (Monterey)
- ✅ macOS 11.0+ (Big Sur)
- ✅ macOS 10.15+ (Catalina)

### Application Types
- ✅ Native AppKit applications
- ✅ SwiftUI applications
- ✅ Electron applications (VS Code, Discord, etc.)
- ✅ Java applications (IntelliJ IDEA, etc.)
- ✅ Web-based applications
- ❌ iOS applications running on Apple Silicon

## 🔧 How It Works

MenuCLI leverages macOS's built-in accessibility infrastructure:

1. **AXUIElement API** - Direct access to application UI elements
2. **System Events** - AppleScript bridge for guaranteed compatibility
3. **CGEvent** - Low-level event simulation for keyboard shortcuts
4. **NSWorkspace** - Application discovery and management

This multi-layered approach ensures compatibility across different application types and macOS versions.

## 🤝 Contributing

We welcome contributions! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### Development Setup

```bash
git clone https://github.com/yourusername/menucli.git
cd menucli
swift build
./test.sh
```

### Reporting Issues

- Use our [issue templates](.github/ISSUE_TEMPLATE/)
- Include macOS version and application details
- Provide menu path that's causing issues
- Run with `--verbose` flag and include output

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

## 🔗 Related Tools

- **[Keyboard Maestro](https://www.keyboardmaestro.com/)** - GUI-based macro automation
- **[Alfred](https://www.alfredapp.com/)** - Launcher with workflow support  
- **[Raycast](https://www.raycast.com/)** - Modern launcher with extensions
- **[cliclick](https://github.com/BlueM/cliclick)** - General mouse/keyboard CLI tool
- **[Hammerspoon](https://www.hammerspoon.org/)** - Lua-based automation framework

MenuCLI focuses specifically on menu automation via command line, making it ideal for shell scripts, CI/CD pipelines, and terminal-based workflows.

---

<div align="center">

**⭐ Star this repo if you find it useful!**

[Report Bug](https://github.com/yourusername/menucli/issues) • [Request Feature](https://github.com/yourusername/menucli/issues) • [Contribute](CONTRIBUTING.md)

</div>