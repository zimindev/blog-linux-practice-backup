gpg --batch --encrypt -r backup@example.com "$name"
rclone copy "$dst" cloud:shop-backups --max-age 25h
