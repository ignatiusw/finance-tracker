# Loading a CSV straight into Lakebase

Research for [issue 7](https://github.com/ignatiusw/finance-tracker/issues/7), checked 2026-12-29 against current official docs. Nothing was tried on a real Databricks account.

## Verdict

**Yes, it is easy enough to leave CSV import out of the v1 app**, for one person who is comfortable in a terminal. After a one-time setup, each month is: export the CSV, run one command to preview, run it again to save.

This depends on three things:

1. **Free Edition accepts a connection from a laptop.** The docs suggest it does but never say so outright. Test this before closing the decision ([test 1](#what-only-a-hands-on-test-can-confirm)).
2. **V1 includes a small loader script and one extra column** on the transactions table to recognise rows already loaded. Without them, repeat loads can create duplicates.
3. **Only the Super Admin loads files.** A load skips the app, so only rules enforced by the database apply.

It is not easy for a non-technical family member. The Databricks screens have no documented CSV upload into a Lakebase table.

## Routes compared

| Route | Works? | Monthly effort | Verdict |
| --- | --- | --- | --- |
| `databricks psql` with a loader script | Documented; Free Edition untested | Two commands | **Use this** |
| DBeaver import wizard | Documented; Free Edition untested | Several clicks, plus running SQL | Good if you prefer a visual tool |
| Databricks notebook | Partly documented | Upload the file, run the notebook | Fallback if the laptop cannot connect |
| Lakebase SQL Editor | Pasted `INSERT`s only; no documented file upload | Turn each row into SQL | Small fixes only |
| Lakebase Tables editor | Adds rows by hand; no documented import | Type every row | No |
| Synced table from Delta | Loads a read-only table | Upload, sync, then copy across | Too much machinery |

## Can a laptop connect, and how does it sign in?

**Documented**

- Lakebase works with [any standard PostgreSQL client](https://docs.databricks.com/aws/en/oltp/projects/postgres-clients), including `psql`, pgAdmin and DBeaver.
- Public connections need [outbound TCP port 5432](https://docs.databricks.com/aws/en/oltp/projects/connection-strings#network-configuration) open on your network, and [SSL is required](https://docs.databricks.com/aws/en/oltp/projects/connection-strings#connection-security).
- Free Edition gives [one Lakebase project with scale-to-zero compute](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations). That page lists no ban on outside Postgres connections. It does rule out private networking and restricts *outbound* internet access from Databricks compute.
- A sleeping database [wakes when a connection arrives](https://docs.databricks.com/aws/en/oltp/projects/scale-to-zero#how-scale-to-zero-works).

**Inference:** a laptop connection should work on Free Edition, because the feature is documented generally and the limits page does not exclude it.

| | OAuth token | Postgres password |
| --- | --- | --- |
| Who | Your Databricks identity; the [project owner's role is created automatically](https://docs.databricks.com/aws/en/oltp/projects/authentication#db-identities) | A separate role you create |
| Lifetime | [One hour, checked only at login](https://docs.databricks.com/aws/en/oltp/projects/authentication#db-identities) | [Does not expire](https://docs.databricks.com/aws/en/oltp/projects/authentication#postgres) |
| Setup | None for the owner | [Off by default for new projects](https://docs.databricks.com/aws/en/oltp/projects/manage-roles#block-connections); must be switched on |
| Best for | `databricks psql` | DBeaver, pgAdmin |

Databricks [recommends passwords for `psql`](https://docs.databricks.com/aws/en/oltp/projects/connect-psql) because tokens expire hourly. For a short monthly load, **this note recommends OAuth instead**: `databricks psql` gets the token for you ([CLI source](https://github.com/databricks/cli/blob/5cda1230bdcaeaa3b76bcda040f9a4539c67a19e/libs/psql/connect.go) passes it as `PGPASSWORD`), so there is no long-lived password to protect.

## Recommended route: `databricks psql`

### Why a loader script

- [`\copy`](https://www.postgresql.org/docs/current/app-psql.html) reads a file on your laptop and needs no superuser rights. Plain `COPY ... FROM 'file'` [reads from the server](https://www.postgresql.org/docs/current/sql-copy.html), so it cannot see your file, and Lakebase [does not allow](https://docs.databricks.com/aws/en/oltp/projects/compatibility) anything needing superuser or local file access.
- Load into a temporary "staging" table first. It holds the bank's columns as text, so the script can convert them, and it is [dropped automatically](https://www.postgresql.org/docs/current/sql-createtable.html).
- Staging also avoids a trap: [`COPY FROM` does not work on tables with row-level security](https://www.postgresql.org/docs/current/sql-copy.html), which v1 may use. A normal `INSERT` does.
- [`ON CONFLICT DO NOTHING`](https://www.postgresql.org/docs/current/sql-insert.html) skips rows whose unique key already exists.

### One-time setup

1. Install `psql` ([`brew install libpq`](https://docs.databricks.com/aws/en/oltp/projects/connect-psql#install-psql), then add it to your PATH as shown there) and the Databricks CLI, [version 0.285 or later](https://docs.databricks.com/aws/en/dev-tools/cli/reference/psql-command).
2. Sign in with [`databricks auth login`](https://docs.databricks.com/aws/en/dev-tools/auth/oauth-u2m).
3. In the v1 schema, give transactions an `import_key` column that may be empty, with a unique rule across account and key. Records entered in the app leave it empty; Postgres [allows many empty values](https://www.postgresql.org/docs/current/ddl-constraints.html) under a unique rule by default.
4. Save the script below as `load.sql`. The table and column names are placeholders until the data model is settled. Each bank layout needs its own version of the staging columns and mapping.

```sql
\set ON_ERROR_STOP on
BEGIN;

-- Same headings, in the same order, as the bank's file. All text at first.
CREATE TEMP TABLE staging ("Date" text, "Description" text, "Amount" text) ON COMMIT DROP;
\copy staging FROM 'import.csv' WITH (FORMAT csv, HEADER MATCH)

-- Column mapping, plus a key that keeps genuine same-day repeats apart.
CREATE TEMP TABLE mapped ON COMMIT DROP AS
SELECT txn_date, amount, description,
       md5(concat_ws('|', txn_date, amount, description,
           row_number() OVER (PARTITION BY txn_date, amount, description))) AS import_key
FROM (SELECT to_date("Date", 'DD/MM/YYYY')             AS txn_date,
             replace("Amount", ',', '')::numeric(14,2) AS amount,
             trim("Description")                       AS description
      FROM staging) s;

-- Warn about records already typed in or posted by a schedule.
SELECT t.txn_date AS existing_date, t.description AS existing, m.*
FROM mapped m
JOIN transactions t ON t.account_id = :account AND t.import_key IS NULL
 AND t.amount = m.amount AND t.txn_date BETWEEN m.txn_date - 3 AND m.txn_date + 3;

INSERT INTO transactions (account_id, txn_date, amount, description, import_key)
SELECT :account, txn_date, amount, description, import_key FROM mapped
ON CONFLICT (account_id, import_key) DO NOTHING
RETURNING txn_date, amount, description;

\if :save
  COMMIT;
\else
  ROLLBACK;
\endif
```

### Each month

1. Export the CSV from the bank and save it as `import.csv` beside `load.sql`. Keep both the file and its folder out of this public repo.
2. Preview. This shows what would be added and possible repeats, then undoes everything:

   ```bash
   databricks psql --project <project> --branch <branch> --endpoint <endpoint> -- \
     -v account=<account-id> -v save=false -f load.sql
   ```

3. If the preview looks right, run it again with `save=true`.

The command form and the `--` for passing options to `psql` are in the [CLI reference](https://docs.databricks.com/aws/en/dev-tools/cli/reference/psql-command). The CLI connects to its default database; add `-d <database>` after the `--` if the app uses another.

### Tested locally

The script was run on a throwaway local PostgreSQL 16.2 with made-up data, not on Lakebase:

| Case | Result |
| --- | --- |
| Preview | Listed the rows, saved nothing |
| Two identical purchases on one day | Both kept |
| Same file loaded twice | Second run added 0 rows |
| Later file overlapping the first | Added only the new row |
| Matching record already typed by hand | Listed as a warning, **still added** |
| Bank changed its column order | Stopped, nothing saved |
| One bad amount | Stopped, nothing saved |

### Limits of the duplicate check

- **Hand-typed and scheduled records are only flagged.** The CSV wording rarely matches, so a person must decide. Anyone who types in transactions *and* loads the same account's CSV will meet this every month. The simplest habit is one method per account.
- If the bank changes a description later (for example, pending to settled), the row looks new. Load only settled transactions.
- Export whole days. A partial day can miscount identical purchases.
- If the bank supplies a transaction ID, use that as `import_key` instead.

### Undoing a bad load

An error or a preview saves nothing. After a mistaken save, Lakebase can [restore to an earlier moment](https://docs.databricks.com/aws/en/oltp/projects/point-in-time-restore) within a window that is 7 days by default, but it creates a new branch and the app must be pointed to it. Previewing first is much easier. Recording a load ID on each row would allow a simple targeted delete.

## Alternative: DBeaver

1. In the project's **Settings > Database connections**, [turn on password connections](https://docs.databricks.com/aws/en/oltp/projects/manage-roles#block-connections), then create a password role with only the access it needs.
2. [Connect DBeaver](https://docs.databricks.com/aws/en/oltp/projects/connect-dbeaver) with the host, database, role and password, and set `sslmode` to `require`.
3. Each month, right-click a permanent staging table, choose **Import Data**, pick the CSV and [map the columns](https://docs.databricks.com/aws/en/oltp/projects/connect-dbeaver#import-and-export-data).
4. Run the mapping and `INSERT ... ON CONFLICT` steps from the script, then empty the staging table.

DBeaver can [apply `ON CONFLICT DO NOTHING` during import](https://dbeaver.com/docs/dbeaver/Data-Import-and-Replace/), but a bank CSV has no `import_key`, so staging is still needed (inference). A long-lived password also has to be kept safe.

## Fallback: notebook

This avoids port 5432 on the laptop, because the connection starts inside Databricks.

1. Upload the CSV to a [Unity Catalog volume](https://docs.databricks.com/aws/en/volumes/volume-files).
2. In a notebook, install `psycopg`, then get a token and connect using the [documented Python example](https://docs.databricks.com/aws/en/oltp/projects/authentication#u2m).
3. Read the file, load it into a staging table, and run the same mapping and insert SQL. `psycopg` cannot run `\copy`, `\set` or `\if`; those belong to `psql`.
4. Delete the CSV from the volume.

Databricks [says notebooks can connect](https://docs.databricks.com/aws/en/oltp/projects/connect-overview), but no current page with full notebook steps was found. Free Edition [limits outbound access to certain trusted domains](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations) without listing them, so both installing `psycopg` and reaching the database need a test.

## Databricks screens

- **Lakebase SQL Editor:** runs SQL, including `INSERT`, and supports [only some `psql` commands](https://docs.databricks.com/aws/en/oltp/projects/sql-editor#meta-cmd). Its docs cover exporting CSV, not importing. `\copy` support is not stated.
- **Tables editor:** [adds and edits records and exports CSV](https://docs.databricks.com/aws/en/oltp/projects/table-editor). No import is documented. The export could serve as a stopgap for CSV export too.
- **Workspace SQL editor:** has [read-write access when attached directly](https://docs.databricks.com/aws/en/oltp/projects/query-sql-editor) to Lakebase, but no meta-commands. Through Unity Catalog it is read-only.
- **Synced tables:** the Postgres copy is [read-only and owned by the sync](https://docs.databricks.com/aws/en/oltp/projects/sync-tables), so the app could not edit those records.

"No import" here means none is documented. The screens themselves were not checked.

## What this means for v1

These are recommendations, not documented facts:

- Add `import_key` and its unique rule to the data model now; it is cheap at the start.
- Put essential rules in the database (required fields, valid account and category), since loads skip the app's checks.
- The script must also fill any other required fields, such as who recorded the transaction, and leave the category empty or set a default.
- Confirm how balances are worked out. If the app stores a running balance, a direct load would leave it wrong.
- The project owner's role has [wide rights, including bypassing row-level security](https://docs.databricks.com/aws/en/oltp/projects/manage-roles-permissions). A mistake in the script is not limited by the app's visibility rules.

## What only a hands-on test can confirm

1. A laptop can reach a **Free Edition** Lakebase project on port 5432, from the home network. This decides the verdict.
2. `databricks psql` signs in on Free Edition and runs `load.sql` end to end, including waking a sleeping database.
3. The owner's role can insert into tables created by the app, with any row-level security in place.
4. Password connections can be switched on in Free Edition (needed only for DBeaver).
5. A Free Edition notebook can install `psycopg` and reach Lakebase (needed only for the fallback).
6. Whether the Lakebase screens offer an undocumented CSV import.
7. The real bank files: headings, date format, text encoding, extra lines, and whether money in and out share one column.

If test 1 fails, try the notebook. If that fails too, CSV import belongs in the app.
