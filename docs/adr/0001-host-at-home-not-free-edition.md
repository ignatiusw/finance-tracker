# Host at home, not on Databricks Free Edition

The app was planned for Databricks Free Edition because it costs nothing, but its [Acceptable Use Policy](https://www.databricks.com/legal/acceptable-use-policy-fe) prohibits personal data, and its [terms](https://www.databricks.com/legal/databricks-free-edition) give Databricks a perpetual, irrevocable licence to use and redistribute the content. The real app and its Postgres database therefore run in containers on a home server. The code stays one plain Node, React and Postgres codebase. V1 is built and tested only for the home server and local development, but avoids choices that would block Databricks Apps and Lakebase, so a later demo can use Free Edition with made-up data only.

## Considered Options

- **Paid Databricks:** allows a normal data agreement, but breaks the zero-cost aim.
- **A free cloud Postgres and web host:** less upkeep, but the data sits with another company and free plans keep little or no restore history.
- **AppKit:** saves work on Databricks, but its server must reach a Databricks workspace to start, which would tie the home app to Databricks.

## Consequences

- Never copy real data to Free Edition, including through a Delta sync.
- Updates, power cuts, disk failure and backups are ours to handle.
- Differences between home, local development and any later Databricks demo stay in configuration, the database connection and finding out which User is signed in.
