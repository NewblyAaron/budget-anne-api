# budget-anne — API

A Rails API backend for a shared family transaction tracking app. Supports multiple users, grouped accounts, categorized transactions, and recurring transaction scheduling.

## Requirements

- [mise](https://mise.jdx.dev)
- PostgreSQL

## Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/NewblyAaron/budget-anne-api.git
cd budget-anne-api
```

### 2. Install tools via mise

```bash
mise install
```

### 3. Install dependencies

```bash
bundle install
```

### 4. Set up environment variables

Copy the example env file and fill in your values:

```bash
cp .env.example .env
```

| Variable | Description |
|---|---|
| `DB_USERNAME` | PostgreSQL username (defaults to `postgres`) |
| `DB_PASSWORD` | PostgreSQL password |
| `DB_HOST` | PostgreSQL host (defaults to `localhost`) |
| `DB_PORT` | PostgreSQL port (defaults to `5432`) |
| `ALLOWED_ORIGINS` | Comma-separated list of allowed CORS origins (production only) |
 
> You will need a running PostgreSQL instance. See [postgresql.org](https://www.postgresql.org/download/) for installation instructions.

### 5. Set up the database

```bash
rails db:create db:migrate
```

### 6. Run the server

```bash
rails s
```

The API will be available at `http://localhost:3000`.

## Running Tests

```bash
bundle exec rspec
```

Coverage reports are generated in `coverage/` after each run and can be viewed by opening `coverage/index.html` in a browser.

## Linting

```bash
bundle exec rubocop
bundle exec rubocop-herb
```

## Tech Stack

- **Framework** — Ruby on Rails (API mode)
- **Database** — PostgreSQL
- **Auth** — JWT
- **Testing** — RSpec, Shoulda Matchers, SimpleCov
- **Linting** — RuboCop, Herb

