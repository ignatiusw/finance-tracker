# What AppKit and Lakebase give us, and what we must build

Research for [issue #5](https://github.com/ignatiusw/finance-tracker/issues/5). Checked 2026-12-29 against AppKit v0.117.1 (source at [`a4f5b65`](https://github.com/databricks/appkit/tree/a4f5b65bf3f1398048b50986c15da34a2a487104)) and Databricks Terraform provider v1.149.0. Everything here comes from reading docs and source; nothing was run. Statements marked **Inference** are ours, not Databricks'.

## Answer

AppKit fits the planned stack. It gives us an Express server, a Vite and React client, a UI kit, and a Lakebase connection pool that refreshes its own credentials. It does not give us a domain model, visibility rules, scheduling or CSV export.

The main choice is how to use Lakebase:

| | `lakebase()` | `database()` |
| --- | --- | --- |
| Status | GA | Beta; its CLI is hidden from help |
| Gives | A `pg.Pool` | Typed tables, migrations, per-developer branches, named operations with a required `authorize` rule |
| Migrations | We build them | Built in, applied when the deployed app starts |
| Gaps for us | Everything above the pool | No decimal, date-only, composite unique, index or check constraint in its schema language |

**Recommendation (inference):** build on `lakebase()` plus an ORM with its own migrations, such as Drizzle, and copy `database()`'s workflow (one branch per developer, migrate on start). The missing column types and the beta status both hurt a finance app. `database()` would save the most work, so prototype it first if its gaps look acceptable.

Separate development from production with **Lakebase branches inside the one project**, not with a second project. Run locally against a development branch, and deploy one production app. That leaves two app slots spare.

Let Terraform own the Lakebase project and branches. Terraform can create the app but cannot deploy its code.

## Release status

- AppKit is pre-1.0: npm `latest` is [0.117.1](https://registry.npmjs.org/@databricks/appkit/latest), and the docs sit under [`v0`](https://developers.databricks.com/docs/appkit/v0/). It is Apache-2.0 ([repo](https://github.com/databricks/appkit)).
- It moves quickly: v0.106.0 shipped on 2026-11-26 and v0.117.0 on 2026-12-22 ([changelog](https://github.com/databricks/appkit/blob/main/CHANGELOG.md)). **Inference:** pin exact versions.
- Stability is set per plugin. GA plugins are "production ready" and follow semver strictly; beta plugins import from `@databricks/appkit/beta` and may change between minor releases ([stability tiers](https://developers.databricks.com/docs/appkit/v0/plugins/stability)).
- `server()` and `lakebase()` carry no beta marker, which means GA ([manifest](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/template/appkit.plugins.json)). `database()` is [beta](https://developers.databricks.com/docs/appkit/v0/plugins/database).
- AppKit supports Lakebase Autoscaling only, not Provisioned ([FAQ](https://developers.databricks.com/docs/appkit/v0/faq)).

## Structure and server

- `databricks apps init` scaffolds `server/`, `client/`, `config/`, `app.yaml` and `databricks.yml` ([project setup](https://developers.databricks.com/docs/appkit/v0/development/project-setup), [template](https://github.com/databricks/appkit/tree/a4f5b65bf3f1398048b50986c15da34a2a487104/template)).
- The server is Express. It serves Vite with hot reload in development and static files in production. Custom routes go through `appkit.server.extend()` ([server plugin](https://developers.databricks.com/docs/appkit/v0/plugins/server)). The Express version is [4.22.3](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/packages/appkit/package.json#L121).
- The template pins React 19.2, TypeScript 7.0.2, Vite 8, Vitest 4, Tailwind 4, Zod 4 and pnpm ([package.json](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/template/package.json)).
- AppKit sends anonymised usage telemetry to Databricks. `DISABLE_APPKIT_INTERNAL_TELEMETRY=true` turns it off ([privacy](https://developers.databricks.com/docs/appkit/v0/privacy)).

## Connection and credentials

- Binding a Lakebase database to the app creates a Postgres role for the app's service principal with `CONNECT` and `CREATE`, and sets the `PG*` variables ([Lakebase app resource](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/lakebase)). We set only `LAKEBASE_ENDPOINT`, using `valueFrom: postgres` ([plugin docs](https://developers.databricks.com/docs/appkit/v0/plugins/lakebase)).
- OAuth tokens last one hour, and expiry is checked only at login, so open connections survive it ([authentication](https://docs.databricks.com/aws/en/oltp/projects/authentication)). The pool caches the token and refreshes it two minutes before expiry ([driver source](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/packages/lakebase/src/token-refresh.ts)).
- **Every query runs as the service principal.** AppKit's current per-user API rejects Lakebase calls; only deprecated paths still open per-user connections ([plugin docs](https://developers.databricks.com/docs/appkit/v0/plugins/lakebase#on-behalf-of-obo--per-user-connections)). Postgres therefore sees one role, and row-level security does not separate users by itself ([database plugin](https://developers.databricks.com/docs/appkit/v0/plugins/database)).
  - **Inference:** enforce visibility in our services. Row-level security would need us to pass the user into each transaction ourselves.
- The Apps proxy identifies the user with `X-Forwarded-User` and `X-Forwarded-Email` ([HTTP headers](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/http-headers)). Trust them only behind that proxy ([execution context](https://developers.databricks.com/docs/appkit/v0/plugins/execution-context)).
- Lakebase wakes from zero within a few hundred milliseconds, and Databricks advises connection retries ([scale to zero](https://docs.databricks.com/aws/en/oltp/projects/scale-to-zero)).
- The plugin's default pool of 105 connections is the whole budget of a 0.5 CU compute ([plugin docs](https://developers.databricks.com/docs/appkit/v0/plugins/lakebase#pool-configuration)). **Inference:** set about 10 for 2 to 6 users.

## Migrations

With `lakebase()` there is no migration tool. The template sample just runs `CREATE TABLE IF NOT EXISTS` at startup ([sample](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/template/server/routes/lakebase/todo-routes.ts)). The pool works with ORMs including Drizzle and Prisma ([driver README](https://github.com/databricks/appkit/blob/main/packages/lakebase/README.md)).

With `database()` ([docs](https://developers.databricks.com/docs/appkit/v0/plugins/database)):

- Tables are declared in `config/database/schema.ts`. `appkit db migrate` writes SQL files that we commit.
- The deployed app applies them on start when `APPKIT_DB_MIGRATE_ON_START=true`. Each runs in its own transaction, one instance at a time. A failure stops the app from starting.
- Migrations only go forward. `appkit db check` validates them in CI without credentials.
- Column types are id, bigid, text, varchar, integer, bigint, boolean, uuid, timestamp, jsonb, enum and foreign key ([source](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/packages/appkit/src/database/schema-builder/columns.ts)). A table takes a name and columns only, so there is nowhere to declare indexes, checks or multi-column uniqueness ([source](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/packages/appkit/src/database/schema-builder/define-schema.ts)).
  - **Inference:** money could be `bigint` minor units, but operation inputs and outputs must be exact JSON types, so it would cross the API as a string. Constraints would be hand-written SQL that `db check` does not verify.

**One rule applies either way:** whoever creates the production tables owns them. If a person runs migrations on production first, the app gets `permission denied` ([plugin docs](https://developers.databricks.com/docs/appkit/v0/plugins/lakebase#local-development)). Let the app's service principal create them.

## Running locally

- `pnpm run dev` runs client and server together with hot reload ([local development](https://developers.databricks.com/docs/appkit/v0/development/local-development)). It signs in through a Databricks CLI profile ([configuration](https://developers.databricks.com/docs/appkit/v0/configuration)) and normally connects to a real Lakebase branch.
- With `NODE_ENV=development`, AppKit adds the developer's own identity headers to local requests ([execution context](https://developers.databricks.com/docs/appkit/v0/plugins/execution-context#real-user-execution-locally)). **Inference:** acting as another family member locally needs a stand-in that we write.
- `@databricks/appkit/testing` boots the app without a workspace, but says a Lakebase test needs a real database or a purpose-built fake ([testing](https://developers.databricks.com/docs/appkit/v0/plugins/testing)).
- The driver accepts a password instead of an endpoint, and allows SSL off ([source](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/packages/lakebase/src/config.ts)). **Inference:** `lakebase()` can probably use an ordinary local Postgres for tests. `database()` cannot be configured that way, because it accepts only [three pool settings](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/packages/appkit/src/plugins/database/config.ts).

## Deployment

- `databricks apps deploy` builds, uploads and starts the app; `--target` picks an environment ([app management](https://developers.databricks.com/docs/appkit/v0/app-management)). Databricks installs dependencies and runs the build on its side, on Node 22 ([deploy](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/deploy), [environment](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/system-env)).
- Apps can deploy from a Git branch, tag or commit, including a subfolder such as `app/`. A public repo needs no Git credential, **but automatic deployment on push requires a private repo**, so ours would need a manual or CI-run deploy ([deploy from Git](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/deploy#deploy-git)).
- The template's `/health` check makes a deploy wait for startup, migrations included, for up to 300 seconds ([database plugin](https://developers.databricks.com/docs/appkit/v0/plugins/database)).
- New apps use zero-downtime deployment, so old and new versions overlap briefly ([zero-downtime](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/zero-downtime-deployments)). **Inference:** migrations must keep the previous version working, and posting Scheduled Transactions must be safe if two instances try at once.
- On Free Edition an app stops 24 hours after it was started, updated or redeployed, and must be restarted ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)).

## What Terraform can manage

| Item | Terraform? | Source |
| --- | --- | --- |
| Lakebase project, branch, endpoint, database, role | Yes, GA | [project](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/postgres_project), [branch](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/postgres_branch) |
| Snapshot schedule | Yes, GA | [snapshot schedule](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/postgres_snapshot_schedule) |
| App, its database binding and Git source | Yes | [app](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/app) |
| App and project permissions | Yes | [permissions](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/permissions) |
| Deploying app code | **No**, left to CI/CD | [app](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/app) |
| Tables and migrations | **No** (inference: no such resource) | |

- The Lakebase guide authenticates Terraform with a service principal using OAuth ([guide](https://docs.databricks.com/aws/en/oltp/projects/automate-with-terraform)). `versions.tf` declares no Databricks provider yet.
- The `production` branch and its endpoint are created with the project, so Terraform adopts them with `replace_existing = true`. Use `prevent_destroy` on the project ([project docs](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/postgres_project)).
- **Avoid two owners (inference).** AppKit's `databricks.yml` also defines the app. Simplest split: Terraform owns the project, branches and snapshots; `databricks.yml` owns the app and its binding. Bundle support for Lakebase resources is itself [beta](https://docs.databricks.com/aws/en/oltp/projects/manage-with-bundles), another reason to keep those in Terraform.

## Development and production

Free Edition allows [three apps and one Lakebase project](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations). A project normally allows [500 branches, one of them protected](https://docs.databricks.com/aws/en/oltp/projects/manage-projects#limits); the Free Edition page states no separate branch limit. Branches are isolated: changes in a child never reach its parent ([branches](https://docs.databricks.com/aws/en/oltp/projects/branches)).

Suggested layout (inference):

| Environment | App | Lakebase branch |
| --- | --- | --- |
| Production | `finance-tracker` | `production`, protected |
| Development | Local | `dev` |
| Staging, only if needed | Second app slot | Expiring branch |

Cautions:

- **A new branch copies its parent's rows, so a branch of production holds real family finances.** `appkit db init` rebuilds the app schema empty by default ([docs](https://developers.databricks.com/docs/appkit/v0/plugins/database#set-up-your-branch)); with `lakebase()` we must clear it ourselves. The easiest fix is to create `dev` before production holds real data.
- Expiring branches last at most [30 days](https://docs.databricks.com/aws/en/oltp/projects/manage-branches#expiration), renewable.
- All environments share one workspace and one usage quota. Exceeding it stops compute for the day, or in extreme cases the month ([limits](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)). Heavy development could therefore take production down.

## Conflicts with `app/CODING_STANDARDS.md`

| Standard | Conflict | Suggested resolution (inference) |
| --- | --- | --- |
| ESLint with `typescript-eslint` | The template lints with [oxlint](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/template/.oxlintrc.json) and pins TypeScript 7.0.2. `typescript-eslint` 8.79.0 declares support only [below 6.1.0](https://registry.npmjs.org/typescript-eslint/latest). | Pin TypeScript to a supported version, or change the standard to oxlint. Decide before scaffolding. |
| `jsx-a11y` rules | Not in the template's lint config. | Add them under either linter. |
| Domain folders layered `types` → `services` → `handlers` → `routes` | `database()` finds operations only directly in [`server/database/routes/`](https://developers.databricks.com/docs/appkit/v0/plugins/database#serve-the-operations). | No conflict with `lakebase()` and custom routes. With `database()`, keep those files as thin calls into services. |
| React Testing Library, Playwright, Storybook | Absent from the template, whose [Vitest config](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/template/vitest.config.ts) uses a Node environment. | Add them ourselves. |

Prettier, Vitest, strict TypeScript and `satisfies` all fit. The template's lint rules go further and ban `as` assertions, `useMemo` and `useCallback`.

## What we must build

- Tables, constraints, and (with `lakebase()`) the migration runner
- Groups, permissions and visibility checks
- Posting and catching up Scheduled Transactions
- CSV export
- All screens, including the mobile layout
- Domain services, typed errors and the extra test tooling
- The deploy pipeline and Terraform configuration

## Only a hands-on test can confirm

1. An AppKit app with a Lakebase binding deploys on Free Edition, including its npm install under the restricted outbound internet access.
2. Free Edition allows extra branches, a protected branch and snapshot schedules, and what quota they use.
3. A service principal with an OAuth secret can be created on Free Edition for Terraform, given there is no account console.
4. HCP Terraform can reach the workspace and adopt the `production` branch without persistent plan differences.
5. Real cold-start time when both the app and Lakebase have stopped.
6. Family members arrive with a stable `X-Forwarded-User` and email.
7. `lakebase()` runs against an ordinary local Postgres.
8. Deploying from the `app/` subfolder of the public repo works end to end.
9. Zero-downtime deployment is active on Free Edition.
