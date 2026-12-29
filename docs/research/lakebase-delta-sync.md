# Does Lakebase sync to Delta on Free Edition?

Research for [#4](https://github.com/ignatiusw/finance-tracker/issues/4). Sources read on 2026-12-29. Nothing here was tested in a workspace.

## Answer

**Not out of the box, and probably not at zero cost.** The native feature, Lakebase Change Data Feed (CDF), cannot write to a catalog on default storage, which is what Free Edition gives you. Databricks documents a way round it on Free Edition: create a catalog on an external location, meaning a cloud bucket you own. Whether Free Edition really accepts such a bucket is unproven, because users report it failing.

**Suggested for v1:** register the Lakebase database in Unity Catalog and run a scheduled job that copies the tables into Delta tables on default storage. Every part is documented and needs no outside account, but the combination needs a short test on Free Edition. It gives periodic snapshots, not continuous sync. Keep the Postgres tables CDF-ready so the native feed can be added later.

## The native feature

| Question | Documented fact |
| --- | --- |
| Current name | Lakebase Change Data Feed. The old [`/lakehouse-sync`](https://docs.databricks.com/aws/en/oltp/projects/lakehouse-sync) address now redirects to [`/lakebase-cdf`](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf). |
| Status | Public Preview since 12 May 2026. "Lakehouse sync (Beta)" is the 12 March 2026 entry, which now links to the CDF page ([release notes](https://docs.databricks.com/aws/en/release-notes/lakebase/)). The [AWS](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf) and [GCP](https://docs.databricks.com/gcp/en/oltp/projects/lakebase-cdf) pages agree. |
| Turning it on | A workspace admin enables it on the workspace Previews page ([CDF](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf#enable-this-preview)). |
| Output | An append-only `lb_<table>_history` Delta table per source table, flushed about every 15 seconds. It holds every change, not the current state ([CDF](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf)). |
| Setup | UI, CLI, SDK, REST, or the Terraform resource `databricks_postgres_cdf_config` ([CDF](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf#set-up-lakebase-cdf)). |

Inference: "Lakehouse Sync" and CDF are the same feature renamed. The redirect and release notes point that way, but no page says so outright.

This is not the same as [synced tables](https://docs.databricks.com/aws/en/oltp/projects/sync-tables), which copy from the lakehouse into Lakebase.

## Storage: the blocker

Documented:

- "Destination catalogs configured with default storage are not supported" ([CDF requirements](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf#requirements)).
- The same section has a Free Edition note: its workspaces use default storage for the initial catalog, so create a catalog whose managed storage location is an external location.
- Serverless workspaces can generally create catalogs in default storage or in your own cloud storage ([default storage](https://docs.databricks.com/aws/en/storage/default-storage)).
- An S3 external location needs your own bucket, an IAM role, and the `CREATE STORAGE CREDENTIAL` and `CREATE EXTERNAL LOCATION` privileges ([S3 setup](https://docs.databricks.com/aws/en/connect/unity-catalog/cloud-storage/s3/s3-external-location-manual)).
- Free Edition does not support "custom workspace storage locations", and limits outbound internet access to trusted domains. The page does not mention external locations or CDF ([limitations](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)).

Inference: "custom workspace storage locations" means the workspace's own storage, not Unity Catalog external locations. Otherwise the two Databricks pages contradict each other.

Weak evidence against: three community threads ([175302](https://community.databricks.com/t5/data-engineering/free-edition-s3-storage-credential-validation-fails-at-quot/td-p/175302), [175318](https://community.databricks.com/t5/data-engineering/databricks-free-edition-aws-s3-storage-credential-validation/td-p/175318), [175650](https://community.databricks.com/t5/data-engineering/databricks-free-edition-aws-s3-unity-catalog-storage-credential/td-p/175650)) report S3 credentials failing the "Assume Role" check on Free Edition. Replies disagree on whether it is a platform limit. The forum blocked direct reading, so this comes from search summaries only.

### Cost of the bucket

- **S3:** pay for what you use, with no minimum charge ([pricing](https://aws.amazon.com/s3/pricing/)). A new AWS free-plan account closes after 6 months or when its credits run out ([AWS Free Tier](https://aws.amazon.com/free/)). Inference: cost would be small at family scale, but not a lasting zero.
- **Cloudflare R2:** 10 GB-month of storage and 1 million write-type operations a month are free ([pricing](https://developers.cloudflare.com/r2/pricing/)). Unity Catalog supports [R2 external locations](https://docs.databricks.com/aws/en/connect/unity-catalog/cloud-storage/external-locations-r2), though Databricks says R2 is [mainly for OpenSharing](https://docs.databricks.com/aws/en/connect/unity-catalog/cloud-storage/). No page read confirms R2 as a CDF destination or on Free Edition.

## What CDF demands of the Postgres tables

All from the [CDF page](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf):

- Postgres 16 to 19, and `REPLICA IDENTITY FULL` on each table. An event trigger can apply it to new tables.
- No partitioned tables. Empty tables do not appear until they have a row.
- A feed covers a whole Postgres schema, including future tables.
- `NUMERIC` needs a declared precision of 38 or less, or it becomes a string. `TIMESTAMPTZ` becomes `TIMESTAMP`; enums and `JSONB` become strings.
- Adding, dropping or retyping a column re-copies the whole table.
- Do not put row filters or column masks on the destination tables: the feed stops writing.

Inference: declare money as, for example, `NUMERIC(19,4)`, and keep anything that should not reach Delta in a separate schema. Assume Postgres row-level visibility rules do not carry over, since the feed reads the write-ahead log. Access to the Delta copy must be controlled separately.

## Quota cost

Documented:

- Free Edition allows one Lakebase project with scale-to-zero compute, one 2X-Small SQL warehouse and 5 concurrent job tasks. Exceeding the quota shuts compute down for the rest of the day, or in extreme cases the month; data is kept ([limitations](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)). No numeric compute allowance is given.
- CDF runs inside the Lakebase compute ([CDF](https://docs.databricks.com/aws/en/oltp/projects/lakebase-cdf#step-2-start-the-change-data-feed)).
- Lakebase suspends after a period without queries or connections: 24 hours by default, adjustable from 60 seconds to 7 days ([scale to zero](https://docs.databricks.com/aws/en/oltp/projects/scale-to-zero)).

Not documented in the pages read: a separate CDF charge, or whether an active feed keeps the compute awake.

**Watch out (inference):** any copy job wakes Lakebase. With the default 24-hour timeout, a daily job could keep it running permanently. A shorter timeout avoids that.

## Options compared

| Option | Works on Free Edition? | Freshness and history | Cost and effort |
| --- | --- | --- | --- |
| **CDF to an external bucket** | Documented as possible; reports of failure | ~15 seconds; full change history | Outside cloud account, probably not zero cost on S3. Needs a view to get current state. |
| **Scheduled copy job** (suggested) | Likely; the combination is not documented for Free Edition | As often as scheduled; snapshots only, so changes between runs are missed | No outside account. One small job, using warehouse or serverless quota plus Lakebase compute. |
| **Query through Unity Catalog, no copy** | Likely | Live; current state only | Least effort, but creates no Delta table. Queries [run on Lakebase compute](https://docs.databricks.com/aws/en/oltp/projects/register-uc#query-registered-databases), shared with the app. |
| **Lakehouse//RT** | Unlikely: Beta, and the [account team must enrol you](https://docs.databricks.com/aws/en/oltp/projects/query-lakehouse-rt) | Live; current state only | No Delta copy. Fails on tables with Postgres row-level security. |

Facts behind the copy job:

- Registering a database creates a read-only catalog, queryable from serverless SQL warehouses, notebooks and jobs. It needs `CREATE CATALOG`. A child branch's database cannot be registered separately ([register](https://docs.databricks.com/aws/en/oltp/projects/register-uc)).
- Managed tables on default storage work with serverless jobs and scheduled SQL ([default storage](https://docs.databricks.com/aws/en/storage/default-storage)).
- Jobs can run on a [schedule](https://docs.databricks.com/aws/en/jobs/scheduled).

Inference: at family scale, replacing each table in full on every run is simplest, and handles edits and deletions without tracking changes. The Delta copy is not a backup by itself, because it sits in the same Free Edition account.

## What only a hands-on test can confirm

Use made-up data only.

### Test A: the scheduled copy (do this first; no outside account)

1. In the Lakebase SQL Editor, on the production branch:
   ```sql
   CREATE SCHEMA sync_test;
   CREATE TABLE sync_test.txn (
     id bigint PRIMARY KEY, amount numeric(19,4) NOT NULL, at timestamptz NOT NULL);
   ALTER TABLE sync_test.txn REPLICA IDENTITY FULL;
   INSERT INTO sync_test.txn VALUES (1, 12.34, now()), (2, 56.78, now());
   ```
2. In Catalog Explorer, choose **Create a catalog**, type **Lakebase Postgres**, **Autoscaling**, then the project, branch and database. Name it `lakebase_live`.
3. In the Databricks SQL editor, replacing `<default_catalog>` with the workspace's own catalog:
   ```sql
   CREATE SCHEMA IF NOT EXISTS <default_catalog>.sync_test;
   CREATE OR REPLACE TABLE <default_catalog>.sync_test.txn AS
   SELECT * FROM lakebase_live.sync_test.txn;
   DESCRIBE TABLE EXTENDED <default_catalog>.sync_test.txn;
   ```
   Pass: two rows, provider is Delta, and `amount` is `DECIMAL(19,4)`.
4. Save the `CREATE OR REPLACE` statement as a job with an hourly schedule. Change one row and delete the other in Postgres. Pass: the next run matches.
5. Set the scale-to-zero timeout to a few minutes. Check that Lakebase suspends between runs, and leave the job for several days to see whether the quota trips.

### Test B: native CDF (only if a bucket is acceptable)

1. Open **Settings > Previews**. Is **Lakebase Change Data Feed** listed, and can it be enabled?
2. In your own cloud account, create an empty bucket. Follow the [S3](https://docs.databricks.com/aws/en/connect/unity-catalog/cloud-storage/s3/s3-external-location-manual) or [R2](https://docs.databricks.com/aws/en/connect/unity-catalog/cloud-storage/external-locations-r2) steps to create a storage credential and external location, then validate them. **This is the deciding step.** If "Assume Role" still fails with a correct self-assuming role and external ID, stop.
3. Create the catalog and destination schema:
   ```sql
   CREATE CATALOG cdf_test MANAGED LOCATION 's3://<bucket>/cdf';
   CREATE SCHEMA cdf_test.feed;
   ```
4. In Lakebase, open **Branch overview > Lakebase CDF > Start**. Choose Postgres schema `sync_test` and destination `cdf_test.feed`.
5. Run `SELECT * FROM wal2delta.tables;` in Postgres. Pass: status reaches `STREAMING`.
6. Insert, update and delete a row. Pass: `cdf_test.feed.lb_txn_history` shows the changes within about a minute.
7. Stop all activity past the scale-to-zero timeout. Does Lakebase suspend with the feed on, and does the feed resume on the next write?
8. After a week, check the bucket's bill and whether the Free Edition quota tripped.

Clean up: click **Disable** on the CDF tab, then remove the job, test catalogs, test schemas, external location, credential and bucket.
