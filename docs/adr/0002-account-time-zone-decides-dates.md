# The Account's time zone decides its dates

Users may view the same Account from different time zones, where one moment can fall on different days or even in different months. Times are stored in UTC, and each Account has a time zone that decides the date shown for its Transactions, the month they count in, and when its Scheduled Transactions are due. This way everyone sees the same dates and totals.

## Considered Options

- **The browser's time zone:** needs no setting and always looks local, but two Users could see different monthly totals for the same Account.
- **One time zone for the whole app:** simplest, but gives the wrong day for an Account held in another time zone.

## Consequences

- The Account's time zone is always displayed. When the browser's differs, the User's local time is shown as well.
- The browser's time zone only pre-fills the time zone of a new Account.
- Grouping by day or month must convert from UTC using the Account's time zone, not the server's or the browser's.
- A Transfer between Accounts in different time zones can fall on a different date in each.
