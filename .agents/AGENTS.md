# RetailOS Clone — Antigravity Coding Rules

Rails 8.1 / Ruby 3.9. API only.

Ruby version manager: **mise**. Always run Ruby, Bundler, and JS tooling (yarn, node) via `mise exec -- <cmd>` — never call them directly. This applies everywhere: subagents, linters, tests, etc.

## Commands

| Task | Command |
|---|---|
| Setup | `bin/setup` |
| Tests | `bundle exec rspec` |
| Ruby lint | `bundle exec rubocop` |
| Ruby lint fix | `bundle exec rubocop -A` |
| Reek | `bundle exec reek` |
| Brakeman | `bin/brakeman --no-pager` |
| Bundler Audit | `bundle exec bundler-audit check --update` |

## Architecture — use correct layer

| Layer | Path | Convention |
|---|---|---|
| Form | `app/forms/` | TBD |
| Interactor | `app/interactors/` | `Interactor`; `context` for I/O; wrap DB in `ApplicationRecord.transaction` |
| Service | `app/services/` | TBD |
| Query | `app/queries/` | TBD |

### Controllers
- `current_user` via `ApplicationController`
- Thin. Delegate mutation to interactor.

### Models
- Inherit `ApplicationRecord`
- Scopes for reusable queries
- No display logic

## Database

PostgreSQL multi-DB:
- `primary` — app data
- `cache` (Solid Cache), `queue` (Solid Queue), `cable` (Solid Cable)

Setup: `bin/rails db:prepare`.

## Testing

- RSpec + FactoryBot + Shoulda Matchers
- Check `spec/factories/` before creating inline test data
- Use the `expect().to` format in tests (e.g., `expect(result.success?).to be(true)`). Do not use `should` syntax.
- Line and Branch coverage should always be 100%.

## Memory

All agent memories and learned preferences for this project live in this file (`AGENTS.md` at the repo root). Do **not** write project-specific memories to `~/.gemini/config/AGENTS.md` (the global user file). When recording a new memory, append it under the relevant section here, or create a new section if none fits.

- **Terse mode**: Caveman full enabled. Drop articles, filler, pleasantries. Fragment OK. Technical exact. Pattern: [thing] [action] [reason]. [next step].


## Agents

| Name | Trigger |
|---|---|
| `orchestrator` | Any task — routes to correct subagent |
| `feature-implementer` | New feature, controller, model, service, view, interactor, form, query, decorator, job |
| `test-writer` | RSpec tests, specs, test coverage |
| `linter` | Rubocop, reek, herb lint, yarn lint |
| `lint-surgeon` | Stubborn lint after auto-fix |
| `bug-researcher` | Find bug cause, trace errors |
| `bug-excavator` | Deep bug hunt when researcher finds no lead |
| `security-assessor` | Security assessment, static security analysis (brakeman), gem CVE check (bundler-audit) |

## Phase 1 Requirements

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
