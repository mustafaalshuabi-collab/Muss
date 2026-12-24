# Backup and Restore

## Local (offline) database

MUSS stores its SQLite database in the application-private documents directory (`getApplicationDocumentsDirectory()/muss.sqlite`) with WAL journaling.

**Backup (from within the app):** Settings → Data → Export Backup. The app checkpoints WAL (`PRAGMA wal_checkpoint(TRUNCATE)`) and exports a versioned JSON snapshot containing all tables plus schema version and SHA-256 checksum. Keep the exported file in encrypted device storage or a private cloud folder.

**Restore:** Settings → Data → Import Backup. The app verifies the checksum and schema version, then replaces the database inside a single transaction. If verification fails, the existing database is untouched. A pre-restore copy of the current database is retained for 7 days.

**Operator CLI (for CI or lab environments):**

```sh
# Backup
sqlite3 muss.sqlite ".backup 'muss-backup-YYYYMMDD.sqlite'"

# Restore
sqlite3 muss.sqlite ".restore 'muss-backup-YYYYMMDD.sqlite'"

# Verify integrity
sqlite3 muss.sqlite "PRAGMA integrity_check; PRAGMA foreign_key_check;"
```

## Cloud (Supabase PostgreSQL)

1. Enable point-in-time recovery (PITR) on the Supabase project.
2. Schedule daily logical backups: `pg_dump --format=custom --no-owner --file=muss-YYYYMMDD.dump "$DATABASE_URL"`.
3. Store dumps encrypted in an access-controlled bucket with a retention policy (e.g. 30 daily, 12 monthly).
4. Test restores quarterly into an isolated project and verify trial balance equality (`sum(debit_base) == sum(credit_base)`) before promoting.

## Disaster recovery checklist

- [ ] Confirm most recent backup checksum and timestamp.
- [ ] Restore into an isolated environment first.
- [ ] Run `PRAGMA integrity_check` / `SELECT` trial-balance equality check.
- [ ] Verify outbox queue state and resolve any `conflict` events manually.
- [ ] Notify organization administrator before switching production traffic.
