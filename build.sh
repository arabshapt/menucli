#!/bin/bash

echo "🔨 Building MenuCLI..."

# Build the project
swift build -c release

if [ $? -eq 0 ]; then
    echo "✅ Build successful!"
    echo ""
    echo "📦 The executable is located at:"
    echo "   .build/release/menu"
    echo ""
    echo "🚀 To install system-wide, run:"
    echo "   sudo cp .build/release/menu /usr/local/bin/"
    echo ""
    echo "⚠️  Remember to grant accessibility permissions when prompted!"
else
    echo "❌ Build failed!"
    exit 1
fi