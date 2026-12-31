# Linux Practice: A Backup Script with Rotation 💾

![Linux Practice: A Backup Script with Rotation](cover.png)

> Write a real Bash backup script: files and a database, checksums, daily and weekly rotation, a restore test, cron and messages.

📖 Read on the blog: [blog.zimin.dev/linux-practice-backup-script-bash-rotation](https://blog.zimin.dev/linux-practice-backup-script-bash-rotation/)

▶️ Live demo: [zimindev.github.io/blog-linux-practice-backup](https://zimindev.github.io/blog-linux-practice-backup/)

Hi, friends! Let's write a backup that you can trust: it checks itself, does not fill the disk and shouts if something is wrong. In the demo ten nights pass in a few seconds.

```bash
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
```

## Why exactly so

- `.part` at the end of the name: while the archive is being written, nobody will take it for a ready one.
- `gzip -t` and `sha256sum`: we will notice a damaged file before it is needed.
- Weekly copies are separate: if you noticed a problem after ten days, there is still something to return to.
- Rotation counts **pieces** and not days. If the backup has not worked for a month, the old copies will not disappear. With `find -mtime +7 -delete` you would have been left with nothing.

## Add a database

```bash
mysqldump --single-transaction --routines --quick shop | gzip > "$work/shop.sql.gz"
zcat "$work/shop.sql.gz" | tail -1 | grep -q 'Dump completed'
```

The second line checks that the dump reached the end. Keep the password in `~/.my.cnf` with rights 600:

`~/.my.cnf`:

```ini
[client]
user=backup
password=secret
```

For PostgreSQL: `pg_dump -Fc shop > shop.dump`, and the password is in `~/.pgpass`.

Put the dump and the files into one archive, so that they are from the same moment.

## Is there enough space

```bash
need=$(du -sk "$src" | cut -f1)
free=$(df -k --output=avail "$dst" | tail -1)
((free > need * 2)) || { echo "Not enough space" >&2; exit 1; }
```

## Encrypt and send away

```bash
gpg --batch --encrypt -r backup@example.com "$name"
rclone copy "$dst" cloud:shop-backups --max-age 25h
```

A copy on the same server will not help if the server burns down. And keep the private GPG key **not** on this server and not only on one laptop.

## A message if something is wrong

```bash
notify() {
  curl -fsS -m 10 "https://api.telegram.org/bot$BOT_TOKEN/sendMessage" \
    -d chat_id="$CHAT_ID" --data-urlencode text="$1" > /dev/null
}
trap 'notify "❌ Backup of the shop failed, line $LINENO"' ERR
```

But if the server is switched off, it will not send anything. So let a service outside also wait for a daily "I am alive": for example, Healthchecks.

## Every night

`/etc/cron.d/shop-backup`:

```text
15 3 * * * backup flock -n /tmp/shop-backup.lock /usr/local/bin/shop-backup >> /var/log/shop-backup.log 2>&1
```

## A rehearsal

Once in a quarter take a clean server or a virtual machine and bring the site up from the backup, with a watch in your hand. You will find out two things: what you forgot to copy, and how long the site will be down on a bad day.

## Ideas

- An option `--list` that shows what there is, with sizes.
- An option `--restore date`.
- Monthly copies, twelve pieces.
- Compare the size with yesterday's: if the archive has become half as large, send a warning.

## Code examples

The demo is in `index.html`, `style.css` and `script.js`. It runs a real Linux in the browser with [v86](https://github.com/copy/v86) and the system from [blog-linux-playground](https://github.com/zimindev/blog-linux-playground). All snippets from the article as separate files:

- [01-intro.sh](examples/01-intro.sh)
- [02-add-a-database.sh](examples/02-add-a-database.sh)
- [03-add-a-database.ini](examples/03-add-a-database.ini)
- [04-is-there-enough-space.sh](examples/04-is-there-enough-space.sh)
- [05-encrypt-and-send-away.sh](examples/05-encrypt-and-send-away.sh)
- [06-a-message-if-something-is-wrong.sh](examples/06-a-message-if-something-is-wrong.sh)
- [07-every-night.txt](examples/07-every-night.txt)

---

Author: [Sasha Zimin](https://zimin.dev) · Blog: [blog.zimin.dev](https://blog.zimin.dev)
