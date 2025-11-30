#!/bin/bash
# Create Blue Raspberry Pi Logo SVG
# This creates a blue raspberry logo from scratch

ICONS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/src/icons"

echo "Creating blue Raspberry Pi logo..."

# Create SVG version of blue raspberry logo
cat > "${ICONS_DIR}/rpi-blue-logo.svg" << 'SVGEOF'
<?xml version="1.0" encoding="UTF-8"?>
<svg width="512" height="512" viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg">
  <!-- Light background -->
  <rect width="512" height="512" fill="#f5f5f5"/>
  
  <!-- Blue Raspberry Pi Logo -->
  <g transform="translate(256, 256)">
    <!-- Leaves (top) -->
    <path d="M -80,-140 Q -100,-120 -100,-90 L -100,-70 Q -100,-50 -85,-40 L -60,-40 Q -45,-40 -35,-50 L -35,-70 Q -35,-90 -50,-110 Z" 
          fill="#1e56ab" stroke="#1e56ab" stroke-width="2"/>
    <path d="M 80,-140 Q 100,-120 100,-90 L 100,-70 Q 100,-50 85,-40 L 60,-40 Q 45,-40 35,-50 L 35,-70 Q 35,-90 50,-110 Z" 
          fill="#1e56ab" stroke="#1e56ab" stroke-width="2"/>
    
    <!-- Berry circles -->
    <ellipse cx="-75" cy="-50" rx="32" ry="40" fill="#1e56ab"/>
    <ellipse cx="75" cy="-50" rx="32" ry="40" fill="#1e56ab"/>
    <ellipse cx="-80" cy="10" rx="35" ry="42" fill="#1e56ab"/>
    <ellipse cx="80" cy="10" rx="35" ry="42" fill="#1e56ab"/>
    <ellipse cx="-55" cy="75" rx="30" ry="38" fill="#1e56ab"/>
    <ellipse cx="55" cy="75" rx="30" ry="38" fill="#1e56ab"/>
    <ellipse cx="0" cy="-55" rx="35" ry="42" fill="#1e56ab"/>
    <ellipse cx="0" cy="15" rx="42" ry="50" fill="#1e56ab"/>
    <ellipse cx="0" cy="95" rx="35" ry="42" fill="#1e56ab"/>
    
    <!-- White cutouts for berry effect -->
    <ellipse cx="-75" cy="-50" rx="20" ry="28" fill="#f5f5f5"/>
    <ellipse cx="75" cy="-50" rx="20" ry="28" fill="#f5f5f5"/>
    <ellipse cx="-80" cy="10" rx="22" ry="30" fill="#f5f5f5"/>
    <ellipse cx="80" cy="10" rx="22" ry="30" fill="#f5f5f5"/>
    <ellipse cx="-55" cy="75" rx="18" ry="26" fill="#f5f5f5"/>
    <ellipse cx="55" cy="75" rx="18" ry="26" fill="#f5f5f5"/>
    <ellipse cx="0" cy="-55" rx="22" ry="30" fill="#f5f5f5"/>
    <ellipse cx="0" cy="15" rx="28" ry="38" fill="#f5f5f5"/>
    <ellipse cx="0" cy="95" rx="22" ry="30" fill="#f5f5f5"/>
  </g>
</svg>
SVGEOF

echo "✓ Created: ${ICONS_DIR}/rpi-blue-logo.svg"

# Convert SVG to PNG if possible
if command -v convert &> /dev/null; then
    echo "Converting SVG to PNG..."
    convert "${ICONS_DIR}/rpi-blue-logo.svg" -resize 512x512 "${ICONS_DIR}/rpi-blue-logo.png"
    echo "✓ Created: ${ICONS_DIR}/rpi-blue-logo.png"
elif command -v inkscape &> /dev/null; then
    echo "Converting SVG to PNG..."
    inkscape "${ICONS_DIR}/rpi-blue-logo.svg" --export-filename="${ICONS_DIR}/rpi-blue-logo.png" --export-width=512 --export-height=512
    echo "✓ Created: ${ICONS_DIR}/rpi-blue-logo.png"
elif command -v rsvg-convert &> /dev/null; then
    echo "Converting SVG to PNG..."
    rsvg-convert -w 512 -h 512 "${ICONS_DIR}/rpi-blue-logo.svg" -o "${ICONS_DIR}/rpi-blue-logo.png"
    echo "✓ Created: ${ICONS_DIR}/rpi-blue-logo.png"
else
    echo "⚠ No SVG converter found. Installing librsvg2-bin..."
    sudo apt install -y librsvg2-bin 2>/dev/null || true
    if command -v rsvg-convert &> /dev/null; then
        rsvg-convert -w 512 -h 512 "${ICONS_DIR}/rpi-blue-logo.svg" -o "${ICONS_DIR}/rpi-blue-logo.png"
        echo "✓ Created: ${ICONS_DIR}/rpi-blue-logo.png"
    else
        echo "⚠ Please install: sudo apt install imagemagick"
        echo "   Or manually convert the SVG to PNG"
    fi
fi

echo ""
echo "✓ Blue logo created!"
echo "Now run: ./apply-blue-branding.sh"
