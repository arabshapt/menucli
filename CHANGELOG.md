# Changelog

All notable changes to MenuCLI will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-01-17

### Added
- 🎉 **Initial release of MenuCLI**
- ✨ **Core Features:**
  - `list` command to enumerate menu items for any running application
  - `click` command to programmatically trigger menu items
  - `check` command to verify menu item existence for conditional scripting
  - `diagnose` command for troubleshooting menu execution methods

- 🔇 **Non-Visual Execution:**
  - `--no-visual` flag for silent menu automation without visual display
  - AppleScript bridge for guaranteed non-visual execution
  - Perfect for background automation and CI/CD pipelines

- 🔤 **Smart Typography Handling:**
  - Automatic conversion of `...` to `…` (ellipsis)
  - Smart quotes normalization (`'` → `'`)
  - Em/en dash handling (`—` → `-`)

- ⚡ **Multiple Execution Methods:**
  - `pick` - Direct AXUIElement action
  - `keyboard` - Keyboard shortcut simulation  
  - `selector` - Objective-C selector invocation
  - `show-and-pick` - Visual menu opening then selection
  - `click` - Traditional click action
  - `--try-all` flag to attempt all methods until success

- 🏗️ **Modern Application Support:**
  - Native AppKit applications
  - SwiftUI applications
  - Electron applications (VS Code, Discord, etc.)
  - Java applications (IntelliJ IDEA, etc.)
  - Web-based applications

- 🛠️ **Developer Experience:**
  - Comprehensive `--verbose` output for debugging
  - `--quiet` mode for script-friendly output
  - `--metrics` flag for performance monitoring
  - Detailed error messages and troubleshooting guidance

- 🔐 **Security & Permissions:**
  - Accessibility API integration
  - Proper permission checking and user guidance
  - Secure execution model

### Technical Implementation
- Swift 5.9+ with modern async/await patterns
- AXUIElement API for direct UI access
- AppleScript System Events bridge
- CGEvent keyboard simulation
- NSWorkspace application discovery
- Swift Argument Parser for robust CLI interface

### Documentation
- Comprehensive README with examples and use cases
- Built-in help system (`--help` for all commands)
- Troubleshooting guide for common issues
- Professional API documentation

### Platform Support
- macOS 10.15 (Catalina) and later
- Intel and Apple Silicon Macs
- Universal binary support

---

## Future Releases

### Planned Features
- 🍺 Homebrew formula for easy installation
- 📱 Menu bar application companion
- 🔄 Menu item state monitoring and change detection
- 📋 Menu structure export to JSON/XML formats
- 🎯 Menu item fuzzy matching and search
- 🔌 Plugin system for custom execution methods
- 📊 Usage analytics and performance optimization
- 🌐 Remote menu control over network
- 🎨 Customizable output formatting
- 🔒 Enhanced security with code signing

### Version Roadmap

#### v1.1.0 (Planned)
- Fuzzy menu item matching
- Menu structure caching for performance
- Homebrew formula
- Enhanced error messages

#### v1.2.0 (Planned)
- JSON output format
- Menu item state monitoring
- Performance improvements

#### v2.0.0 (Planned)
- Plugin architecture
- Menu bar companion app
- Remote control capabilities
- Breaking changes for improved API design

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on how to contribute to this changelog and the project.

## Release Notes Format

Each release follows this format:
- **Added** for new features
- **Changed** for changes in existing functionality  
- **Deprecated** for soon-to-be removed features
- **Removed** for now removed features
- **Fixed** for any bug fixes
- **Security** for vulnerability fixes