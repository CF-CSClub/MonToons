#!/bin/bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REFERENCE_DIR="$ROOT_DIR/Reference"
REPORT_DIR="$ROOT_DIR/tools/reports"
RUNTIME_MANIFEST_PATH="$REPORT_DIR/asset_manifest.csv"
REFERENCE_MANIFEST_PATH="$REPORT_DIR/reference_manifest.csv"

mkdir -p "$REFERENCE_DIR" "$REPORT_DIR"

get_dimensions() {
  local image_path="$1"
  sips -g pixelWidth -g pixelHeight "$image_path" | awk '
    /pixelWidth:/ { width=$2 }
    /pixelHeight:/ { height=$2 }
    END { print width "," height }
  '
}

get_pdf_pages() {
  local pdf_path="$1"
  pdfinfo "$pdf_path" | awk -F: '
    /^Pages:/ {
      gsub(/^[ \t]+/, "", $2)
      print $2
      exit
    }
  '
}

rule_for() {
  local rel_path="$1"

  case "$rel_path" in
    Battle\ Maps/*.png)
      printf 'battle_map,2560,keep\n'
      ;;
    Character\ Artwork/Advanced/*)
      printf 'character_art_advanced,2048,keep\n'
      ;;
    Character\ Artwork/In-Training/*)
      printf 'character_art_in_training,1536,keep\n'
      ;;
    Character\ Tokens/*)
      printf 'character_token,1024,pad-square\n'
      ;;
    Terrain\ \&\ Obstacles/*Hex*.png)
      printf 'terrain_hex,1024,pad-square\n'
      ;;
    Terrain\ \&\ Obstacles/*Token*.png)
      printf 'terrain_token,1024,pad-square\n'
      ;;
    Terrain\ \&\ Obstacles/*Symbols/*.png)
      printf 'terrain_symbol,512,keep\n'
      ;;
    Terrain\ \&\ Obstacles/Obstacles/*.png)
      printf 'terrain_obstacle,1024,keep\n'
      ;;
    Gameplay\ Symbols/Keyword\ Abilities/*.png)
      printf 'gameplay_keyword,768,keep\n'
      ;;
    Gameplay\ Symbols/Status\ Effects/*.png)
      printf 'gameplay_status,768,keep\n'
      ;;
    Gameplay\ Symbols/General/*.png)
      printf 'gameplay_general,512,keep\n'
      ;;
    Gameplay\ Symbols/Bonuses/*.png)
      printf 'gameplay_bonus,512,keep\n'
      ;;
    Bonus\ Symbols/*.png)
      printf 'bonus_symbol,512,keep\n'
      ;;
    *)
      printf 'preserve,0,keep\n'
      ;;
  esac
}

reference_dest_for() {
  local rel_path="$1"
  local base_name
  base_name="$(basename "$rel_path")"

  case "$rel_path" in
    MonToons_Rules.pdf)
      printf '%s/Rules/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
    Battle\ Maps/Copy\ of\ Battle\ Map\ -\ Editable\ Template.pdf)
      printf '%s/Battle Maps/Templates/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
    Battle\ Maps/*.pdf)
      printf '%s/Battle Maps/Printable/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
    Character\ Sheets\ \(Advanced\)/Full\ Color/*.pdf)
      printf '%s/Character Sheets/Advanced/Full Color/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
    Character\ Sheets\ \(Advanced\)/Black\ \&\ White/*.pdf)
      printf '%s/Character Sheets/Advanced/Black and White/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
    Character\ Sheets\ \(In-Training\)/*.pdf)
      printf '%s/Character Sheets/In-Training/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
    *)
      printf '%s/Misc/%s\n' "$REFERENCE_DIR" "$base_name"
      ;;
  esac
}

reference_category_for() {
  local rel_path="$1"

  case "$rel_path" in
    MonToons_Rules.pdf)
      printf 'rulesbook\n'
      ;;
    Battle\ Maps/Copy\ of\ Battle\ Map\ -\ Editable\ Template.pdf)
      printf 'battle_map_template\n'
      ;;
    Battle\ Maps/*.pdf)
      printf 'battle_map_pdf\n'
      ;;
    Character\ Sheets\ \(Advanced\)/Full\ Color/*.pdf)
      printf 'character_sheet_advanced_full_color\n'
      ;;
    Character\ Sheets\ \(Advanced\)/Black\ \&\ White/*.pdf)
      printf 'character_sheet_advanced_black_white\n'
      ;;
    Character\ Sheets\ \(In-Training\)/*.pdf)
      printf 'character_sheet_in_training\n'
      ;;
    *)
      printf 'reference_misc\n'
      ;;
  esac
}

process_image() {
  local src_path="$1"
  local rel_path="${src_path#"$ROOT_DIR"/}"
  local category
  local max_size
  local mode
  local before_w
  local before_h
  local after_w
  local after_h
  local action="unchanged"

  IFS=',' read -r category max_size mode <<< "$(rule_for "$rel_path")"
  IFS=',' read -r before_w before_h <<< "$(get_dimensions "$src_path")"

  if [[ "$max_size" -gt 0 ]]; then
    if [[ "$before_w" -gt "$max_size" || "$before_h" -gt "$max_size" ]]; then
      sips --resampleHeightWidthMax "$max_size" "$src_path" >/dev/null
      action="resized"
    fi

    if [[ "$mode" == "pad-square" ]]; then
      IFS=',' read -r after_w after_h <<< "$(get_dimensions "$src_path")"
      if [[ "$after_w" -ne "$max_size" || "$after_h" -ne "$max_size" ]]; then
        sips --padToHeightWidth "$max_size" "$max_size" "$src_path" >/dev/null
        if [[ "$action" == "unchanged" ]]; then
          action="padded"
        else
          action="resized+padded"
        fi
      fi
    fi
  fi

  IFS=',' read -r after_w after_h <<< "$(get_dimensions "$src_path")"
  printf '"%s","%s",%s,%s,%s,%s,"%s","%s"\n' \
    "$rel_path" "$category" "$before_w" "$before_h" "$after_w" "$after_h" "$mode" "$action" >> "$RUNTIME_MANIFEST_PATH"
}

process_pdf() {
  local src_path="$1"
  local rel_path="${src_path#"$ROOT_DIR"/}"
  local target_path
  local category
  local page_count

  target_path="$(reference_dest_for "$rel_path")"
  category="$(reference_category_for "$rel_path")"
  page_count="$(get_pdf_pages "$src_path")"

  mkdir -p "$(dirname "$target_path")"
  mv -f "$src_path" "$target_path"

  printf '"%s","%s","%s",%s,"moved"\n' \
    "$rel_path" "${target_path#"$ROOT_DIR"/}" "$category" "$page_count" >> "$REFERENCE_MANIFEST_PATH"
}

printf 'source_path,category,before_width,before_height,after_width,after_height,mode,action\n' > "$RUNTIME_MANIFEST_PATH"
printf 'source_path,target_path,category,pages,action\n' > "$REFERENCE_MANIFEST_PATH"

while IFS= read -r -d '' image_path; do
  process_image "$image_path"
done < <(find "$ROOT_DIR" -type f -iname '*.png' ! -path "$ROOT_DIR/godot_ready/*" ! -path "$REFERENCE_DIR/*" ! -path "$REPORT_DIR/*" -print0)

while IFS= read -r -d '' pdf_path; do
  process_pdf "$pdf_path"
done < <(find "$ROOT_DIR" -type f -iname '*.pdf' ! -path "$ROOT_DIR/godot_ready/*" ! -path "$REFERENCE_DIR/*" -print0)

printf 'Optimized PNG assets in place.\n'
printf 'Moved reference PDFs into %s\n' "$REFERENCE_DIR"
printf 'Wrote runtime manifest to %s\n' "$RUNTIME_MANIFEST_PATH"
printf 'Wrote reference manifest to %s\n' "$REFERENCE_MANIFEST_PATH"
