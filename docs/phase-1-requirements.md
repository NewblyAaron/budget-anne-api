# Phase 1 Requirements

### Authentication
- As a user, I can sign up with my name, email, and password.
- As a user, I can log in and log out of my account.
- As a user, I can reset my password via email.

### Groups
- As a user, I can create a group with a name and currency.
- As an owner, I can edit my group's name and settings.
- As an owner, I can delete a group.
- As a user, I can belong to multiple groups.
- As a user, I can switch between my groups.

### Roles
- **Owner**: Created the group. Full control over settings, members, and data.
- **Member**: Invited to the group. Can view and add/edit their own transactions.

### Accounts
- As an owner or member, I can add an account to the group (wallet, bank account, credit card, etc.).
- As an owner or member, I can edit or remove an account.
- As a user, I can see the current balance of each account.

### Categories
- As an owner, I can create spending categories for the group (e.g. Groceries, Utilities).
- As an owner, I can edit or delete a category.

### Transactions
- As an owner or member, I can log a transaction (income, expense, or transfer) with an amount, category, account, date, and optional note.
- As an owner or member, I can edit a transaction I created.
- As an owner, I can edit or delete any transaction in the group.
- As a user, I can view all transactions across all members in the group.
- As a user, I can filter transactions by type, category, account, or member.
