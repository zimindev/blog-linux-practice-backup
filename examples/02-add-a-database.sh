mysqldump --single-transaction --routines --quick shop | gzip > "$work/shop.sql.gz"
zcat "$work/shop.sql.gz" | tail -1 | grep -q 'Dump completed'
