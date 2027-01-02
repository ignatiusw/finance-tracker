# Finance Tracker

A shared record of one family's money: where it sits, where it went, and what is coming up. For personal, non-commercial use.

## Language

**Account**:
A place where money sits or is owed, such as a bank account, credit card, cash or loan.
_Avoid_: Wallet, user account, login

**Account Type**:
What sort of place an **Account** is: Bank, Cash, Credit Card, Loan, Investment or Other. It affects how the **Account** is shown, never how its balance is worked out.
_Avoid_: Kind, category

**Archived Account**:
An **Account** no longer in use, such as a closed credit card, whose past **Transactions** still count. Its **Scheduled Transactions** stop until it is brought back into use.
_Avoid_: Closed account, deleted account

**Overall Balance**:
The total, for each currency, of the **Accounts** a **User** has chosen to count as their own. Each **User** chooses separately, so two **Users** can see different totals.
_Avoid_: Net worth, grand total

**Credit Limit**:
The most that can be owed on a Bank, Credit Card or Loan **Account**, such as an agreed overdraft. It is optional, and is never part of the balance.
_Avoid_: Opening balance, spending limit

**Available**:
What can still be spent or drawn from an **Account**: its balance plus any **Credit Limit**. Below zero, the **Account** is overdrawn.
_Avoid_: Remaining, headroom

**User**:
A person the **Super Admin** has added to the app. Being able to reach the app does not make someone a User.
_Avoid_: Account, member, profile

**Super Admin**:
The one **User** who oversees the whole app, and can see and change everything in every **Group** without belonging to it.
_Avoid_: Owner, root, superuser

**Group**:
A set of **Users** together with the **Accounts** they share, such as Parents or Whole Family. Sharing a Group is the only way a **User** other than the **Super Admin** can see an **Account**.
_Avoid_: Household, team, space, circle

**Group Role**:
What a **User** is within one **Group**: **Member** or **Viewer**. A **User** can have a different one in each **Group**, and the strongest applies to an **Account** reached through several.
_Avoid_: Permission, access level

**Member**:
A **User** whose **Group Role** lets them see and change everything in the **Group**'s **Accounts**.
_Avoid_: Admin, editor

**Viewer**:
A **User** whose **Group Role** lets them see the **Group**'s **Accounts** but not change them.
_Avoid_: Guest, read-only user

**Transaction**:
A record, with a date and time, that changes the balance of an **Account**. It never lies in the future.
_Avoid_: Entry, record, payment

**Transaction Type**:
What a **Transaction** is: Income, Expense, Transfer or Adjustment. A refund is Income, not a negative Expense.
_Avoid_: Kind, category

**Transfer**:
A single **Transaction** that moves money from one **Account** to another, such as paying off a credit card. It is neither Income nor Expense.
_Avoid_: Payment, repayment, linked transactions

**Adjustment**:
A **Transaction** that corrects an **Account**'s balance to match the real one. It is neither Income nor Expense.
_Avoid_: Correction, reconciliation

**Category**:
The one reason given for an Income or Expense **Transaction**, chosen from a shared two-level list, such as Transport or Transport > Fuel. Each Category belongs to either Income or Expense.
_Avoid_: Tag, label, type

**Archived Category**:
A **Category** no longer offered for new **Transactions**, whose past **Transactions** still count. It can be brought back into use.
_Avoid_: Hidden category, deleted category

**Label**:
An optional marker from a list shared by every **User**, such as Tax Refundable. A **Transaction** can have several, whatever its **Transaction Type**.
_Avoid_: Tag, category

**Scheduled Transaction**:
An Income, Expense or **Transfer** planned for the future, either once or with a **Repeat**, such as wages, rent or a bill. It is set either to post automatically when due or to wait for a **User** to post it.
_Avoid_: Recurring payment, standing order, subscription

**Repeat**:
The pattern a **Scheduled Transaction** follows, such as every 2 weeks. A one-off has none.
_Avoid_: Frequency, recurrence, occurrence

**Occurrence**:
One time a **Scheduled Transaction** falls due, such as the rent due on 1 March. Its due date can be moved without affecting the others. It is either posted, which creates a **Transaction**, or skipped, and only once.
_Avoid_: Repeat, instance

**Import**:
One file of past **Transactions** added together by a **User**. It can be undone as a whole.
_Avoid_: Upload, load, sync
