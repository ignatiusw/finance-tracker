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
An **Account** no longer in use, such as a closed credit card, whose past **Transactions** still count. It can be brought back into use.
_Avoid_: Closed account, deleted account

**Overall Balance**:
The total, for each currency, of the **Accounts** a **User** has chosen to count as their own. Each **User** chooses separately, so two **Users** can see different totals.
_Avoid_: Net worth, grand total

**User**:
A person who signs in to the app.
_Avoid_: Account, member, profile

**Super Admin**:
The **User** who oversees the whole app and can see every **Account**.
_Avoid_: Owner, root, superuser

**Transaction**:
A record, with a date and time, that changes the balance of an **Account**. It never lies in the future.
_Avoid_: Entry, record, payment

**Transaction Type**:
What a **Transaction** is: Income, Expense, Transfer or Adjustment. A refund is Income, not a negative Expense.
_Avoid_: Kind, category

**Adjustment**:
A **Transaction** that corrects an **Account**'s balance to match the real one. It is neither Income nor Expense.
_Avoid_: Correction, reconciliation

**Category**:
The one reason given for an Income or Expense **Transaction**, chosen from a shared two-level list, such as Transport > Fuel. Each Category belongs to either Income or Expense.
_Avoid_: Tag, label, type

**Label**:
An optional marker from a list shared by every **User**, such as Tax Refundable. A **Transaction** can have several, whatever its **Transaction Type**.
_Avoid_: Tag, category

**Scheduled Transaction**:
A **Transaction** planned for the future, either once or repeating, such as wages, rent or a bill. It is set either to post automatically when due or to wait for a **User** to post it.
_Avoid_: Recurring payment, standing order, subscription
