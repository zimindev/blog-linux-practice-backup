need=$(du -sk "$src" | cut -f1)
free=$(df -k --output=avail "$dst" | tail -1)
((free > need * 2)) || { echo "Not enough space" >&2; exit 1; }
