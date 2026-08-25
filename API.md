# Budget Anne API Documentation

Welcome to the **Budget Anne API**. This API is built with Ruby on Rails 8.1 and supports user authentication, multi-group financial tracking, group memberships/roles (Owner and Member), accounts (wallets, bank accounts, credit cards), spending categories, and transaction logging.

---

## General Information

- **Content-Type**: `application/json` (both request body and response)
- **Base Path**: All API endpoints start from the root of the server.
- **Authentication**: Bearer Token Authentication. Pass the JWT access token in the `Authorization` header:
  ```http
  Authorization: Bearer <access_token>
  ```
- **Group Context**: For sub-resources (accounts, categories, transactions, memberships), the group ID must be provided in the URL path.

### Error Handling

The API returns standard HTTP status codes. Error responses have a consistent JSON structure:

```json
{
  "error": "Detailed error message describing what went wrong.",
  "code": "error_code",
  "details": {}
}
```

#### Common Error Codes:
- `forbidden`: Access token is missing or user does not have permission.
- `expired_token`: The provided access token is expired.
- `invalid_token`: The provided token is malformed or invalid.
- `not_found`: The requested resource or group does not exist (or the user does not have access).
- `validation_failed`: Model validations failed (e.g., missing parameters, duplicate category name).
- `parameter_missing`: Required parameter structure is missing.

---

## Authentication API

All endpoints in this section do not require authentication headers, except where specified.

### 1. Sign Up
Register a new user account.

- **URL**: `/auth/signup`
- **Method**: `POST`
- **Payload**:
  Can be flat or wrapped in a `registration` key.
  ```json
  {
    "display_name": "John Doe",
    "email": "john.doe@example.com",
    "password": "securepassword123",
    "password_confirmation": "securepassword123"
  }
  ```
- **Response** (Status: `201 Created`):
  ```json
  {
    "user": {
      "id": 1,
      "email": "john.doe@example.com",
      "display_name": "John Doe"
    },
    "access_token": "jwt_access_token_here",
    "refresh_token": "jwt_refresh_token_here"
  }
  ```

### 2. Log In
Authenticate an existing user.

- **URL**: `/auth/login`
- **Method**: `POST`
- **Payload**:
  Can be flat or wrapped in a `session` key.
  ```json
  {
    "email": "john.doe@example.com",
    "password": "securepassword123"
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "user": {
      "id": 1,
      "email": "john.doe@example.com",
      "display_name": "John Doe"
    },
    "access_token": "jwt_access_token_here",
    "refresh_token": "jwt_refresh_token_here"
  }
  ```

### 3. Refresh Token
Retrieve a new access token and refresh token by providing a valid refresh token.

- **URL**: `/auth/refresh`
- **Method**: `POST`
- **Payload/Headers**:
  Send in body or via header `X-Refresh-Token`:
  ```json
  {
    "refresh_token": "jwt_refresh_token_here"
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "access_token": "new_jwt_access_token_here",
    "refresh_token": "new_jwt_refresh_token_here"
  }
  ```

### 4. Log Out
Invalidate the current session and destroy the refresh token.

- **URL**: `/auth/logout`
- **Method**: `DELETE`
- **Payload/Headers**:
  Send in body or via header `X-Refresh-Token`:
  ```json
  {
    "refresh_token": "jwt_refresh_token_here"
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Successfully logged out."
  }
  ```

### 5. Request Password Reset
Send a password reset email if the address exists.

- **URL**: `/auth/password/forgot`
- **Method**: `POST`
- **Payload**:
  ```json
  {
    "email": "john.doe@example.com"
  }
  ```
- **Response** (Status: `200 OK` - returns success regardless of email existence to prevent user enumeration):
  ```json
  {
    "message": "If your email exists in our system, you will receive a password reset link shortly."
  }
  ```

### 6. Reset Password
Reset the password using the token received via email.

- **URL**: `/auth/password/reset`
- **Method**: `POST`
- **Payload**:
  ```json
  {
    "token": "reset_token_from_email",
    "password": "newsecurepassword123",
    "password_confirmation": "newsecurepassword123"
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Your password has been reset successfully."
  }
  ```

---

## Groups API

Requires authentication headers.

### 1. List Groups
List all groups the authenticated user belongs to.

- **URL**: `/groups`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "name": "Family Group",
      "currency": "PHP",
      "settings": {},
      "role": "owner",
      "created_at": "2026-06-30T00:00:00.000Z",
      "updated_at": "2026-06-30T00:00:00.000Z"
    }
  ]
  ```

### 2. Show Group
Retrieve details of a specific group.

- **URL**: `/groups/:id`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "name": "Family Group",
    "currency": "PHP",
    "settings": {},
    "role": "owner",
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 3. Create Group
Create a new group. The creating user automatically becomes the **owner**.

- **URL**: `/groups`
- **Method**: `POST`
- **Payload**:
  ```json
  {
    "name": "New Family Group",
    "currency": "PHP"
  }
  ```
- **Response** (Status: `201 Created`):
  ```json
  {
    "id": 2,
    "name": "New Family Group",
    "currency": "PHP",
    "settings": {},
    "role": "owner",
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 4. Update Group
Edit group settings or name. **Only the Owner can update a group.**

- **URL**: `/groups/:id`
- **Method**: `PATCH` / `PUT`
- **Payload**:
  ```json
  {
    "name": "Updated Family Group Name",
    "settings": {
      "theme": "dark"
    }
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "name": "Updated Family Group Name",
    "currency": "PHP",
    "settings": {
      "theme": "dark"
    },
    "role": "owner",
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 5. Delete Group
Delete a group. **Only the Owner can delete a group.**

- **URL**: `/groups/:id`
- **Method**: `DELETE`
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Group successfully deleted."
  }
  ```

---

## Group Memberships API

Requires authentication headers. Users can be invited/added by email.

### 1. List Group Members
Get a list of all memberships and associated user details in the group.

- **URL**: `/groups/:group_id/members`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "role": "owner",
      "user": {
        "id": 1,
        "email": "owner@example.com",
        "display_name": "Owner Name"
      },
      "created_at": "2026-06-30T00:00:00.000Z"
    },
    {
      "id": 2,
      "role": "member",
      "user": {
        "id": 2,
        "email": "member@example.com",
        "display_name": "Member Name"
      },
      "created_at": "2026-06-30T00:00:00.000Z"
    }
  ]
  ```

### 2. Add/Invite Member
Add a user to the group by email. **Only the Owner can invite new members.**

- **URL**: `/groups/:group_id/memberships`
- **Method**: `POST`
- **Payload**:
  ```json
  {
    "email": "newmember@example.com"
  }
  ```
- **Response** (Status: `201 Created`):
  ```json
  {
    "id": 3,
    "role": "member",
    "user": {
      "id": 3,
      "email": "newmember@example.com",
      "display_name": "New Member Name"
    },
    "created_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 3. Remove Member / Leave Group
Remove a member from the group.
- **Owners** can remove any membership (except their own owner membership).
- **Members** can delete their own membership to leave the group.

- **URL**: `/groups/:group_id/memberships/:id`
- **Method**: `DELETE`
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Member successfully removed."
  }
  ```

---

## Accounts API

Requires authentication headers. Allows owners and members to manage bank accounts, wallets, credit cards, etc.

### 1. List Accounts
List all accounts in the group and see their current balances.

- **URL**: `/groups/:group_id/accounts`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "name": "Cash Wallet",
      "account_type": "wallet",
      "balance": "500.0",
      "group_id": 1,
      "created_at": "2026-06-30T00:00:00.000Z",
      "updated_at": "2026-06-30T00:00:00.000Z"
    },
    {
      "id": 2,
      "name": "Savings Account",
      "account_type": "bank_account",
      "balance": "15000.0",
      "group_id": 1,
      "created_at": "2026-06-30T00:00:00.000Z",
      "updated_at": "2026-06-30T00:00:00.000Z"
    }
  ]
  ```

### 2. Show Account
Retrieve details of a specific account in the group.

- **URL**: `/groups/:group_id/accounts/:id`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "name": "Cash Wallet",
    "account_type": "wallet",
    "balance": "500.0",
    "group_id": 1,
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 3. Create Account
Add an account to the group. **Both Owner and Member can create accounts.**

- **URL**: `/groups/:group_id/accounts`
- **Method**: `POST`
- **Payload**:
  Must be wrapped under the `account` key.
  ```json
  {
    "account": {
      "name": "Visa Credit Card",
      "account_type": "credit_card",
      "balance": "-250.0"
    }
  }
  ```
  *Note*: Supported `account_type` values are `wallet`, `bank_account`, and `credit_card`.

- **Response** (Status: `201 Created`):
  ```json
  {
    "id": 3,
    "name": "Visa Credit Card",
    "account_type": "credit_card",
    "balance": "-250.0",
    "group_id": 1,
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 4. Update Account
Edit details of an existing account. **Both Owner and Member can update accounts.**

- **URL**: `/groups/:group_id/accounts/:id`
- **Method**: `PATCH` / `PUT`
- **Payload**:
  Must be wrapped under the `account` key.
  ```json
  {
    "account": {
      "name": "My Main Wallet",
      "balance": "600.0"
    }
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "name": "My Main Wallet",
    "account_type": "wallet",
    "balance": "600.0",
    "group_id": 1,
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 5. Delete Account
Remove an account from the group. **Both Owner and Member can delete accounts.**

- **URL**: `/groups/:group_id/accounts/:id`
- **Method**: `DELETE`
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Account successfully deleted."
  }
  ```

---

## Categories API

Requires authentication headers. Allows spending category management.

### 1. List Categories
List all categories configured for the group.

- **URL**: `/groups/:group_id/categories`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "name": "Groceries",
      "group_id": 1,
      "created_at": "2026-06-30T00:00:00.000Z",
      "updated_at": "2026-06-30T00:00:00.000Z"
    },
    {
      "id": 2,
      "name": "Utilities",
      "group_id": 1,
      "created_at": "2026-06-30T00:00:00.000Z",
      "updated_at": "2026-06-30T00:00:00.000Z"
    }
  ]
  ```

### 2. Show Category
Get a specific category's details.

- **URL**: `/groups/:group_id/categories/:id`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "name": "Groceries",
    "group_id": 1,
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 3. Create Category
Create a new category. **Only the Owner can create categories.**

- **URL**: `/groups/:group_id/categories`
- **Method**: `POST`
- **Payload**:
  Must be wrapped under the `category` key.
  ```json
  {
    "category": {
      "name": "Entertainment"
    }
  }
  ```
- **Response** (Status: `201 Created`):
  ```json
  {
    "id": 3,
    "name": "Entertainment",
    "group_id": 1,
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 4. Update Category
Rename a category. **Only the Owner can update categories.**

- **URL**: `/groups/:group_id/categories/:id`
- **Method**: `PATCH` / `PUT`
- **Payload**:
  Must be wrapped under the `category` key.
  ```json
  {
    "category": {
      "name": "Fun & Games"
    }
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 3,
    "name": "Fun & Games",
    "group_id": 1,
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 5. Delete Category
Delete a category. **Only the Owner can delete categories.**

- **URL**: `/groups/:group_id/categories/:id`
- **Method**: `DELETE`
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Category successfully deleted."
  }
  ```

---

## Transactions API

Requires authentication headers. Used to record financial events.

### 1. List Transactions
List all transactions in the group. Supports filtering by various parameters.

- **URL**: `/groups/:group_id/transactions`
- **Method**: `GET`
- **Query Parameters**:
  - `type`: Filter by transaction type (`income`, `expense`, or `transfer`).
  - `category_id`: Filter by specific category ID.
  - `account_id`: Filter transactions involving this account (either as source `account_id` or destination `to_account_id`).
  - `user_id`: Filter by the user who logged the transaction.

- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "amount": "100.0",
      "transaction_type": "expense",
      "category_id": 1,
      "account_id": 1,
      "to_account_id": null,
      "user_id": 1,
      "group_id": 1,
      "date": "2026-06-30",
      "note": "Groceries purchase",
      "created_at": "2026-06-30T00:00:00.000Z",
      "updated_at": "2026-06-30T00:00:00.000Z"
    }
  ]
  ```

### 2. Show Transaction
Retrieve detailed information about a single transaction.

- **URL**: `/groups/:group_id/transactions/:id`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "amount": "100.0",
    "transaction_type": "expense",
    "category_id": 1,
    "account_id": 1,
    "to_account_id": null,
    "user_id": 1,
    "group_id": 1,
    "date": "2026-06-30",
    "note": "Groceries purchase",
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 3. Create Transaction
Log a transaction. **Both Owner and Member can create transactions.**

- **URL**: `/groups/:group_id/transactions`
- **Method**: `POST`
- **Payload**:
  Must be wrapped under the `transaction` key.
  ```json
  {
    "transaction": {
      "amount": 150.00,
      "transaction_type": "expense",
      "account_id": 1,
      "category_id": 2,
      "date": "2026-06-30",
      "note": "Lunch with team"
    }
  }
  ```
  *Note*: Supported `transaction_type` values are `income`, `expense`, and `transfer`. For `transfer` type, both `account_id` (source) and `to_account_id` (destination) should be specified.

- **Response** (Status: `201 Created`):
  ```json
  {
    "id": 2,
    "amount": "150.0",
    "transaction_type": "expense",
    "category_id": 2,
    "account_id": 1,
    "to_account_id": null,
    "user_id": 1,
    "group_id": 1,
    "date": "2026-06-30",
    "note": "Lunch with team",
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 4. Update Transaction
Update transaction details.
- **Owners** can update any transaction in the group.
- **Members** can only update transactions they created themselves.

- **URL**: `/groups/:group_id/transactions/:id`
- **Method**: `PATCH` / `PUT`
- **Payload**:
  Must be wrapped under the `transaction` key.
  ```json
  {
    "transaction": {
      "amount": 175.00
    }
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 2,
    "amount": "175.0",
    "transaction_type": "expense",
    "category_id": 2,
    "account_id": 1,
    "to_account_id": null,
    "user_id": 1,
    "group_id": 1,
    "date": "2026-06-30",
    "note": "Lunch with team",
    "created_at": "2026-06-30T00:00:00.000Z",
    "updated_at": "2026-06-30T00:00:00.000Z"
  }
  ```

### 5. Delete Transaction
Delete a transaction.
- **Owners** can delete any transaction in the group.
- **Members** can only delete transactions they created themselves.

- **URL**: `/groups/:group_id/transactions/:id`
- **Method**: `DELETE`
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Transaction successfully deleted."
  }
  ```

---

## Recurring Transactions API

Requires authentication headers.

### 1. List Recurring Transactions
List all recurring transactions set up in the group.

- **URL**: `/groups/:group_id/recurring-transactions`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "name": "Netflix Subscription",
      "amount": "15.99",
      "transaction_type": "expense",
      "frequency": "monthly",
      "start_date": "2026-08-01",
      "next_due_date": "2026-09-01",
      "auto_logged": true,
      "category_id": 1,
      "account_id": 1,
      "to_account_id": null,
      "user_id": 1,
      "group_id": 1,
      "note": "Shared account",
      "created_at": "2026-08-01T00:00:00.000Z",
      "updated_at": "2026-08-01T00:00:00.000Z"
    }
  ]
  ```

### 2. Show Recurring Transaction
Retrieve details of a specific recurring transaction.

- **URL**: `/groups/:group_id/recurring-transactions/:id`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "name": "Netflix Subscription",
    "amount": "15.99",
    "transaction_type": "expense",
    "frequency": "monthly",
    "start_date": "2026-08-01",
    "next_due_date": "2026-09-01",
    "auto_logged": true,
    "category_id": 1,
    "account_id": 1,
    "to_account_id": null,
    "user_id": 1,
    "group_id": 1,
    "note": "Shared account",
    "created_at": "2026-08-01T00:00:00.000Z",
    "updated_at": "2026-08-01T00:00:00.000Z"
  }
  ```

### 3. Create Recurring Transaction
Set up a new recurring transaction.
- **URL**: `/groups/:group_id/recurring-transactions`
- **Method**: `POST`
- **Payload**:
  Must be wrapped under `recurring_transaction`.
  ```json
  {
    "recurring_transaction": {
      "name": "Monthly Salary",
      "amount": 3500.00,
      "transaction_type": "income",
      "frequency": "monthly",
      "start_date": "2026-08-01",
      "account_id": 1,
      "auto_logged": true
    }
  }
  ```
- **Response** (Status: `21 Created`):
  ```json
  {
    "id": 2,
    "name": "Monthly Salary",
    "amount": "3500.0",
    "transaction_type": "income",
    "frequency": "monthly",
    "start_date": "2026-08-01",
    "next_due_date": "2026-08-01",
    "auto_logged": true,
    "category_id": null,
    "account_id": 1,
    "to_account_id": null,
    "user_id": 1,
    "group_id": 1,
    "note": null,
    "created_at": "2026-08-01T00:00:00.000Z",
    "updated_at": "2026-08-01T00:00:00.000Z"
  }
  ```

### 4. Update Recurring Transaction
Edit a recurring transaction.
- **Owners** can update any recurring transaction in the group.
- **Members** can update recurring transactions they created.

- **URL**: `/groups/:group_id/recurring-transactions/:id`
- **Method**: `PATCH` / `PUT`
- **Payload**:
  ```json
  {
    "recurring_transaction": {
      "amount": 18.99
    }
  }
  ```
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "amount": "18.99"
  }
  ```

### 5. Delete Recurring Transaction
Delete a recurring transaction.
- **Owners** can delete any recurring transaction in the group.
- **Members** can delete recurring transactions they created.

- **URL**: `/groups/:group_id/recurring-transactions/:id`
- **Method**: `DELETE`
- **Response** (Status: `200 OK`):
  ```json
  {
    "message": "Recurring transaction successfully deleted."
  }
  ```

### 6. Manually Log Reminder Transaction
Manually record a reminder-based recurring transaction into the ledger and advance its next due date. Accepts optional overriding `amount`, `date`, or `note`.

- **URL**: `/groups/:group_id/recurring-transactions/:id/log`
- **Method**: `POST`
- **Payload** (Optional):
  ```json
  {
    "amount": 125.50,
    "note": "Adjusted July bill"
  }
  ```
- **Response** (Status: `201 Created`):
  ```json
  {
    "transaction": {
      "id": 10,
      "amount": "125.5",
      "date": "2026-08-15"
    },
    "recurring_transaction": {
      "id": 1,
      "next_due_date": "2026-09-15"
    }
  }
  ```

### 7. Calendar View
Retrieve upcoming due dates for recurring transactions projected within a date range.

- **URL**: `/groups/:group_id/recurring-transactions/calendar`
- **Method**: `GET`
- **Query Parameters**:
  - `start_date`: YYYY-MM-DD (Defaults to beginning of current month)
  - `end_date`: YYYY-MM-DD (Defaults to end of current month)
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "name": "Electric Bill",
      "amount": "120.0",
      "transaction_type": "expense",
      "frequency": "monthly",
      "due_date": "2026-08-15",
      "auto_logged": false,
      "category_id": 2,
      "account_id": 1,
      "to_account_id": null
    }
  ]
  ```

---

## Notifications API

Requires authentication headers.

### 1. List Notifications
Get all payment reminders and notifications for the user in the group.

- **URL**: `/groups/:group_id/notifications`
- **Method**: `GET`
- **Response** (Status: `200 OK`):
  ```json
  [
    {
      "id": 1,
      "title": "Upcoming Recurring Payment: Electric Bill",
      "message": "Your recurring payment for Electric Bill of 120.0 is due on 2026-08-15.",
      "due_date": "2026-08-15",
      "read_at": null,
      "recurring_transaction_id": 1,
      "user_id": 1,
      "group_id": 1,
      "created_at": "2026-08-12T00:00:00.000Z",
      "updated_at": "2026-08-12T00:00:00.000Z"
    }
  ]
  ```

### 2. Mark Notification as Read
Mark a specific notification as read.

- **URL**: `/groups/:group_id/notifications/:id/read`
- **Method**: `PATCH`
- **Response** (Status: `200 OK`):
  ```json
  {
    "id": 1,
    "read_at": "2026-08-13T10:00:00.000Z"
  }
  ```

