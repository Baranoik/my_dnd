#!/usr/bin/env bash
# obsidian_export.sh — собирает все заметки из хранилища Obsidian в один файл.
#
# Использование:
#   ./obsidian_export.sh /путь/к/хранилищу [выходной_файл] [макс_размер_части_МБ]
#
# Примеры:
#   ./obsidian_export.sh ~/Documents/MyVault
#   ./obsidian_export.sh ~/Documents/MyVault vault.txt 5
#
# Если указан третий аргумент, результат режется на части по N МБ
# (vault.txt.part_aa, vault.txt.part_ab, ...), чтобы их было удобно загружать в чат.

set -euo pipefail

VAULT="${1:-}"
OUT="${2:-vault_export.txt}"
SPLIT_MB="${3:-}"

if [[ -z "$VAULT" || ! -d "$VAULT" ]]; then
  echo "Использование: $0 /путь/к/хранилищу [выходной_файл] [макс_размер_части_МБ]" >&2
  exit 1
fi

VAULT="$(cd "$VAULT" && pwd)"

# Папки, которые пропускаем
EXCLUDES=(-path '*/.obsidian' -o -path '*/.trash' -o -path '*/.git' -o -path '*/node_modules')

: > "$OUT"

{
  echo "# OBSIDIAN VAULT EXPORT"
  echo "# Хранилище: $(basename "$VAULT")"
  echo "# Дата экспорта: $(date '+%Y-%m-%d %H:%M:%S')"
  echo
  echo "## СТРУКТУРА (заметки .md)"
  (cd "$VAULT" && find . \( "${EXCLUDES[@]}" \) -prune -o -type f -name '*.md' -print | sort | sed 's|^\./||')
  echo
  echo "## ВЛОЖЕНИЯ (только имена файлов, не md)"
  (cd "$VAULT" && find . \( "${EXCLUDES[@]}" \) -prune -o -type f ! -name '*.md' -print | sort | sed 's|^\./||') || true
  echo
  echo "################################################################"
  echo
} >> "$OUT"

COUNT=0
while IFS= read -r -d '' file; do
  rel="${file#"$VAULT"/}"
  {
    echo "=================== FILE: $rel ==================="
    cat "$file"
    echo
    echo
  } >> "$OUT"
  COUNT=$((COUNT + 1))
done < <(find "$VAULT" \( "${EXCLUDES[@]}" \) -prune -o -type f -name '*.md' -print0 | sort -z)

SIZE_BYTES=$(wc -c < "$OUT" | tr -d ' ')
echo "Готово: $COUNT заметок → $OUT ($((SIZE_BYTES / 1024)) КБ)"

if [[ -n "$SPLIT_MB" ]]; then
  split -b "${SPLIT_MB}m" "$OUT" "${OUT}.part_"
  echo "Разбито на части по ${SPLIT_MB} МБ:"
  ls -1 "${OUT}".part_*
fi
