notify() {
  curl -fsS -m 10 "https://api.telegram.org/bot$BOT_TOKEN/sendMessage" \
    -d chat_id="$CHAT_ID" --data-urlencode text="$1" > /dev/null
}
trap 'notify "❌ Backup of the shop failed, line $LINENO"' ERR
