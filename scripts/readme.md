# Scripts

Utility scripts for working with the Pension Planner SQLite database.

## `demo-data.sql`

Seeds the local database with demo users and sample pension data.

### What it does

- Removes any existing `alice` or `bob` demo users and their related rows before inserting fresh data, so it is safe to re-run.
- Creates two users, both with password `pension!`:
  - `alice`
  - `bob`
- Inserts user settings, tags, pensions, pension statements, state pension records, other income records, and tag links for both users.
- Inserts `CREATE` audit rows for the seeded pensions, statements, state pensions, and other income so audit views have initial history.
- Runs a quick verification query at the end showing counts of pensions, statements, state pensions, and other incomes per demo user.

### Notes

- Run against the SQLite database used by the backend, typically `data/pension.db` from the project root.
- Date columns (`LocalDate`) are stored as epoch milliseconds. The script uses `12:00` with the `utc` modifier to avoid daylight-saving day shifts.
- Ensure no other tool has an open write transaction on the database, or the insert may fail with `database is locked`.

### Usage

From the project root, using Python:

```bash
python3 -c "import sqlite3,pathlib; c=sqlite3.connect('data/pension.db'); c.executescript(pathlib.Path('scripts/demo-data.sql').read_text()); c.close()"
```

Or, if the `sqlite3` CLI is installed:

```bash
sqlite3 data/pension.db < scripts/demo-data.sql
```

## `demo-data-cleanup.sql`

Removes the demo data created by `demo-data.sql`.

### What it does

- Deletes rows belonging to the `alice` and `bob` demo users from pension/audit/tag/settings/user tables.
- Removes the demo users themselves.
- Wraps the cleanup in a transaction and enables `PRAGMA foreign_keys = ON`.

### Usage

From the project root, using Python:

```bash
python3 -c "import sqlite3,pathlib; c=sqlite3.connect('data/pension.db'); c.executescript(pathlib.Path('scripts/demo-data-cleanup.sql').read_text()); c.close()"
```

Or, if the `sqlite3` CLI is installed:

```bash
sqlite3 data/pension.db < scripts/demo-data-cleanup.sql
```
