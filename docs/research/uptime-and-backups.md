# Uptime and backups on Databricks Free Edition

Research for issue #6. Sources read 29 December 2026. No Databricks account was used, so nothing here has been tested.

"Documented" means the linked page says it. "Inference" is a conclusion drawn from those pages.

## Answer

**Does Lakebase back up automatically on Free Edition? Partly, and not enough to meet "no data loss".**

- Lakebase keeps a rolling change history by default: 7 days, adjustable from 2 to 30. That covers mistakes such as a bad delete or migration.
- Scheduled snapshots exist but are **off by default**.
- Both are inside the same Lakebase project. Databricks can delete a Free Edition account and its data, so neither protects against losing the account. An off-platform copy is required.

**Recommended setup** (inference from the facts below)

1. **Post Scheduled Transactions from a Databricks job that writes to Lakebase directly.** It then does not matter whether the app is running. Also catch up when the app starts, and make posting safe to repeat.
2. **Restart the app from a scheduled job** using the documented start API. Treat it as best effort.
3. **Set the history window to 30 days and turn on daily snapshots**, if Free Edition allows both.
4. **Run a daily `pg_dump` from outside Databricks**, encrypt it before it is stored, and keep it somewhere private. A scheduled workflow in a separate **private** GitHub repo is the simplest free option.
5. **Sign in at least monthly, and create a notebook within 60 days of sign-up**, to stay clear of the inactivity rule.

With a daily dump, losing the account could still lose up to a day of entries. Dump more often if that is too much.

## Decide first: the terms may not allow this data

This goes beyond backups and affects the whole platform choice.

- The Free Edition Acceptable Use Policy bans storing "Prohibited Data", which includes anything that constitutes "personal data" or "personal information" under applicable law, confidential information, and financial account numbers. ([AUP](https://www.databricks.com/legal/acceptable-use-policy-fe))
- The Free Edition Terms say to limit content to data "you can afford to lose", or have accessed by others. They say to expect no privacy, that Databricks personnel have access, and that Databricks gets a perpetual licence to use the content, including to train AI models. ([Terms, sections 4 and 6](https://www.databricks.com/legal/databricks-free-edition))
- Databricks may delete content or accounts at any time, for any reason, without notice. ([Terms, section 8](https://www.databricks.com/legal/databricks-free-edition))

**Inference:** a family's named transactions plausibly count as personal data. Not storing account numbers does not settle this. Backups reduce the loss risk but not the privacy or terms risk. This is a reading of the text, not legal advice.

## Restarting the app

**Documented**

- An app runs for up to 24 hours after being started, updated or redeployed, then stops. "You can restart the app at any time." ([Free Edition limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations))
- `POST /api/2.0/apps/{name}/start` starts the last active deployment, so no redeploy is needed. A matching stop call exists. ([Apps API](https://docs.databricks.com/api/apps/v1/start-app)) The CLI equivalent is `databricks apps start NAME`. ([CLI](https://docs.databricks.com/aws/en/dev-tools/cli/reference/apps-commands))
- `CAN BUILD` permission on the app is enough to start and stop it. ([App permissions](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/permissions))

**Do the rules discourage automated restarts?**

- No text was found that bans them. The limits page refers to a "fair usage policy" but does not link to one, and no published copy was found.
- The AUP does ban "using any means to bypass System usage limitations". ([AUP, use 8](https://www.databricks.com/legal/acceptable-use-policy-fe)) The 24-hour stop exists "to help manage resource usage". ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations))
- **Inference:** one restart a day uses a documented feature and looks low risk. Automation meant to keep the app up around the clock is a grey area. Since downtime is acceptable, restarting once each morning is the cautious choice.

**Inference:** the docs do not say whether calling start on an app that is already running resets its 24 hours. A job that stops and then starts the app avoids relying on that.

## Scheduled jobs

**Documented**

- Limit: 5 concurrent job tasks per account. ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations))
- Going over quota shuts down workspace compute for the rest of the day, or in extreme cases the month. Data is not deleted. The quota's size is not published on that page. ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations))
- Jobs can run on a cron schedule in a chosen time zone. Runs can be delayed by several minutes. Hourly jobs can be skipped at daylight-saving changes unless set to UTC. ([Scheduled jobs](https://docs.databricks.com/aws/en/jobs/scheduled))
- Serverless jobs may retry failed tasks automatically, unless this is turned off. ([Serverless jobs](https://docs.databricks.com/aws/en/jobs/run-serverless-jobs))
- Lakebase can be reached from Databricks notebooks. ([Quickstart](https://docs.databricks.com/aws/en/oltp/projects/connect-overview))
- `pg_cron` is not in the supported extension list, so the database cannot schedule its own work that way. ([Extensions](https://docs.databricks.com/aws/en/oltp/projects/extensions))

**Inference**

- One or two short daily jobs fit easily within the task limit. Their share of the quota can only be measured.
- Retries mean posting must be idempotent, for example with a unique key on Scheduled Transaction plus due date.
- If the quota runs out, the jobs stop too. Catch-up must cover any number of missed days.
- Lakebase compute sleeps after 24 idle hours by default. ([Scale to zero](https://docs.databricks.com/aws/en/oltp/projects/scale-to-zero)) A daily job or dump could therefore keep it awake permanently. Set a timeout of a few minutes to save quota.

## What Lakebase includes

| Feature | Default | Range | Source |
|---|---|---|---|
| Point-in-time restore | On, 7 days | 2 to 30 days | [Restore](https://docs.databricks.com/aws/en/oltp/projects/point-in-time-restore) |
| Scheduled snapshots | **Off** | Daily, weekly or monthly; kept up to 35 days | [Snapshots](https://docs.databricks.com/aws/en/oltp/projects/snapshots) |
| Manual snapshots | None | Up to 10; can be kept until deleted | [Snapshots](https://docs.databricks.com/aws/en/oltp/projects/snapshots) |
| Recovering a deleted project | 7 days | Can be skipped by a permanent delete | [Manage projects](https://docs.databricks.com/aws/en/oltp/projects/manage-projects) |

- These are the general Lakebase pages. The Free Edition page lists only "one Lakebase project per account, with scale-to-zero compute". It neither confirms nor excludes these features. ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations))
- Restoring creates a new root branch, and the app must then be pointed at it. A project can have 3 root branches. ([Restore](https://docs.databricks.com/aws/en/oltp/projects/point-in-time-restore))
- Committed writes are replicated across availability zones, so ordinary hardware failure is covered. ([Architecture](https://docs.databricks.com/aws/en/oltp/projects/architecture))
- Snapshot storage has been billable since 1 June 2026. How that applies to Free Edition is not stated. ([Snapshots](https://docs.databricks.com/aws/en/oltp/projects/snapshots))
- Databricks itself points to `pg_dump` for storing full backups outside Lakebase. ([pg_dump](https://docs.databricks.com/aws/en/oltp/projects/pg-dump-restore))

## If the account is deleted

**Documented**

- An account may count as inactive after more than 60 days without a login, **or if no notebook is created within 60 days of sign-up**. It may then be suspended or terminated and its data deleted. ([AUP](https://www.databricks.com/legal/acceptable-use-policy-fe))
- No grace period or recovery route is given. Free Edition has no support or SLA. ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations))

**Inference:** assume nothing inside Databricks survives, including history, snapshots, volumes and Delta copies. The 7-day project recovery is for a project deleted by its owner, not for a closed account. App use and automated logins may not count as the owner "logging in".

## Copying backups out for free

Free Edition limits outbound access to "a limited set of trusted domains" and does not list them. ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)) So do not push from Databricks. **Pull from outside**: Lakebase documents public Postgres connections on port 5432. ([Connect](https://docs.databricks.com/aws/en/oltp/projects/connect))

| Option | For | Against |
|---|---|---|
| **Scheduled workflow in a private GitHub repo** (suggested) | Unattended. GitHub Free includes $12 of compute a month and 500 MB of artifacts. ([billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)) Artifacts can be kept up to 400 days. ([retention](https://docs.github.com/en/organizations/managing-organization-settings/configuring-the-retention-period-for-github-actions-artifacts-and-logs-in-your-organization)) | Database credential held in GitHub. See the terms note below. |
| Same workflow, stored in Cloudflare R2 | 10 GB a month free. ([pricing](https://developers.cloudflare.com/r2/pricing/)) Bucket locks can block deletion. ([locks](https://developers.cloudflare.com/r2/buckets/bucket-locks/)) | Another account to manage. |
| Scheduled `pg_dump` on a home computer | No credential or data goes to another service. | Runs only when that computer is on. |

**Do not run it from this public repo**

- Anyone signed in to GitHub with read access can download workflow artifacts. ([artifacts](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts)) For a public repo, that is effectively any GitHub user (inference).
- In a public repo, scheduled workflows are switched off after 60 days without repository activity. ([schedule event](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)) Backups would stop once development goes quiet.

**Details that matter**

- GitHub says hosted runners should not be used for activity "unrelated to the production, testing, deployment, or publication of the software project" in that repo. ([Actions terms](https://docs.github.com/en/site-policy/github-terms/github-terms-for-additional-products-and-features)) A small backup of the project's own database is arguably related, but this is not explicit. The home computer option avoids the question.
- Scheduled runs can be delayed or dropped at busy times, especially on the hour. ([schedule event](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)) Pick an odd minute, and check the age of the latest backup.
- Databricks recommends a native Postgres password role for `pg_dump`, because OAuth tokens expire hourly. The client version must match the database. ([pg_dump](https://docs.databricks.com/aws/en/oltp/projects/pg-dump-restore)) New projects default to Postgres 18. ([Manage projects](https://docs.databricks.com/aws/en/oltp/projects/manage-projects))
- If visibility rules use Postgres row security, `pg_dump` fails unless its role can bypass them. ([PostgreSQL](https://www.postgresql.org/docs/current/app-pgdump.html)) Lakebase lets a password role be given `BYPASSRLS`. ([Roles](https://docs.databricks.com/aws/en/oltp/projects/postgres-roles))
- Encrypt to a public key in the workflow. Keep the private key off GitHub and Databricks, in two places. Losing it makes every backup useless.

## What only a hands-on test can confirm

Use made-up data.

1. **History window.** Lakebase App > project > Settings > History window. Note the default, set it to 30 days, save and reload.
2. **Snapshots.** Backup & Restore > Edit schedule > Daily, keep 35 days. Check the next day that a snapshot exists and no payment was requested.
3. **Restore.** Add a row, note the time, delete the row, then restore to the noted time. Confirm the row is on the new branch and time how long it takes to repoint the app.
4. **Restart from a job.**
   1. Create a notebook that runs `from databricks.sdk import WorkspaceClient; WorkspaceClient().apps.start("<app>")`.
   2. Stop the app, run the notebook as a job, and confirm the app returns.
   3. Separately, call start on an app that has been running for 12 hours. See whether it stops 12 or 24 hours later.
5. **Posting without the app.** Stop the app. From a scheduled job, connect to Lakebase and insert a row. Run it twice and confirm there is one row.
6. **External dump.**
   1. In Lakebase, create a password role with read access to every table and sequence.
   2. From a computer outside Databricks, run `docker run --rm -e DATABASE_URL -v "$PWD:/out" postgres:18 sh -c 'pg_dump -Fc -d "$DATABASE_URL" -f /out/test.dump'`, with `DATABASE_URL` set and the image version matching the project.
   3. Repeat from a GitHub-hosted runner.
7. **Restore the dump.** Load it into an empty local Postgres with `pg_restore --no-owner --no-privileges`. Compare row counts and Account balances. Repeat every few months.
8. **Quota.** Run the jobs and the dump daily for two weeks with a short scale-to-zero timeout. Record any quota warning or shutdown, and whether the dump still connects during a shutdown.

A test cannot settle how Databricks applies the inactivity, personal data or automated restart rules. Only Databricks can answer those.
