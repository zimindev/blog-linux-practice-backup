#!/bin/bash
set -euo pipefail

# ---------- settings ----------
src=$HOME/site
dst=$HOME/backups
keep_daily=3
keep_weekly=2

# ---------- the script ----------
backup() {                                      # $1 is a date
  local day=$1 kind=daily name
  [[ $(date -d "$day" +%u) == 7 ]] && kind=weekly
  name=$dst/$kind/site-$day.tar.gz
  mkdir -p "$dst/$kind"

  tar -czf "$name.part" -C "$(dirname "$src")" --exclude='*/cache' "$(basename "$src")"
  gzip -t "$name.part"
  mv "$name.part" "$name"
  (cd "$dst/$kind" && sha256sum "$(basename "$name")" > "$(basename "$name").sha256")
  echo "$day  $kind"
}

rotate() {                                      # $1 folder, $2 how many to keep
  local old
  [[ -d $dst/$1 ]] || return 0
  find "$dst/$1" -name '*.tar.gz' | sort -r | tail -n +$(($2 + 1)) | while read -r old; do
    rm -- "$old" "$old.sha256"
    echo "            removed $(basename "$old")"
  done
}

check() {                                       # restore the last one somewhere aside
  local last test
  last=$(find "$dst" -name '*.tar.gz' -printf '%f %p\n' | sort | tail -1 | cut -d' ' -f2)
  (cd "$(dirname "$last")" && sha256sum --quiet -c "$(basename "$last").sha256")
  test=$(mktemp -d)
  tar -xzf "$last" -C "$test"
  diff -r --exclude=cache "$src" "$test/site" && echo "Restored and compared: $(basename "$last")"
  rm -r "$test"
}

# ---------- ten nights ----------
mkdir -p "$src/cache" && echo tmp > "$src/cache/x"
for n in {0..9}; do
  echo "news $n" >> "$src/index.html"
  backup "$(date -d "2027-01-11 + $n days" +%F)"
  rotate daily $keep_daily
  rotate weekly $keep_weekly
done

echo; check
tree --noreport "$dst"
