#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/Luvu/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
CATALOG="$ROOT/LuvuMessages/Assets.xcassets"
OUT="$CATALOG/iMessage App Icon.stickersiconset"
MAIN_BRAND="$ROOT/Luvu/Assets.xcassets/BrandMark.imageset"
MESSAGES_BRAND="$CATALOG/BrandMark.imageset"

test -f "$SOURCE"
rm -rf "$OUT" "$MAIN_BRAND" "$MESSAGES_BRAND"
mkdir -p "$OUT" "$MAIN_BRAND" "$MESSAGES_BRAND"

for BRAND_DIR in "$MAIN_BRAND" "$MESSAGES_BRAND"; do
  /usr/bin/sips -z 256 256 "$SOURCE" --out "$BRAND_DIR/brand-mark.png" >/dev/null
  cat > "$BRAND_DIR/Contents.json" <<'JSON'
{
  "images": [
    {
      "filename": "brand-mark.png",
      "idiom": "universal",
      "scale": "1x"
    }
  ],
  "info": {
    "author": "xcode",
    "version": 1
  }
}
JSON
done

cat > "$CATALOG/Contents.json" <<'JSON'
{
  "info": {
    "author": "xcode",
    "version": 1
  }
}
JSON

square_icon() {
  name="$1"
  size="$2"
  /usr/bin/sips -z "$size" "$size" "$SOURCE" --out "$OUT/$name" >/dev/null
}

rect_icon() {
  name="$1"
  width="$2"
  height="$3"
  stem="${name%.png}"
  square="$OUT/.${stem}-square.png"
  bmp="$OUT/.${stem}.bmp"
  padded="$OUT/.${stem}-padded.bmp"

  /usr/bin/sips -z "$height" "$height" "$SOURCE" --out "$square" >/dev/null
  /usr/bin/sips -s format bmp "$square" --out "$bmp" >/dev/null
  /usr/bin/sips -p "$height" "$width" --padColor FCF9F4 "$bmp" --out "$padded" >/dev/null
  /usr/bin/sips -s format png "$padded" --out "$OUT/$name" >/dev/null
  rm -f "$square" "$bmp" "$padded"
}

square_icon "iphone_29x29_2x.png" 58
square_icon "iphone_29x29_3x.png" 87
rect_icon "iphone_60x45_2x.png" 120 90
rect_icon "iphone_60x45_3x.png" 180 135
square_icon "ipad_29x29_2x.png" 58
rect_icon "ipad_67x50_2x.png" 134 100
rect_icon "ipad_74x55_2x.png" 148 110
square_icon "ios-marketing_1024x1024_1x.png" 1024
rect_icon "universal_27x20_2x.png" 54 40
rect_icon "universal_27x20_3x.png" 81 60
rect_icon "universal_32x24_2x.png" 64 48
rect_icon "universal_32x24_3x.png" 96 72
rect_icon "ios-marketing_1024x768_1x.png" 1024 768

cat > "$OUT/Contents.json" <<'JSON'
{
  "images": [
    {"size":"29x29","idiom":"iphone","filename":"iphone_29x29_2x.png","scale":"2x"},
    {"size":"29x29","idiom":"iphone","filename":"iphone_29x29_3x.png","scale":"3x"},
    {"size":"60x45","idiom":"iphone","filename":"iphone_60x45_2x.png","scale":"2x"},
    {"size":"60x45","idiom":"iphone","filename":"iphone_60x45_3x.png","scale":"3x"},
    {"size":"29x29","idiom":"ipad","filename":"ipad_29x29_2x.png","scale":"2x"},
    {"size":"67x50","idiom":"ipad","filename":"ipad_67x50_2x.png","scale":"2x"},
    {"size":"74x55","idiom":"ipad","filename":"ipad_74x55_2x.png","scale":"2x"},
    {"size":"1024x1024","idiom":"ios-marketing","filename":"ios-marketing_1024x1024_1x.png","scale":"1x"},
    {"size":"27x20","idiom":"universal","filename":"universal_27x20_2x.png","scale":"2x","platform":"ios"},
    {"size":"27x20","idiom":"universal","filename":"universal_27x20_3x.png","scale":"3x","platform":"ios"},
    {"size":"32x24","idiom":"universal","filename":"universal_32x24_2x.png","scale":"2x","platform":"ios"},
    {"size":"32x24","idiom":"universal","filename":"universal_32x24_3x.png","scale":"3x","platform":"ios"},
    {"size":"1024x768","idiom":"ios-marketing","filename":"ios-marketing_1024x768_1x.png","scale":"1x","platform":"ios"}
  ],
  "info":{"author":"xcode","version":1}
}
JSON

echo "Generated full iMessage app icon set."
