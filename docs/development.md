# Development

## With Docker

```bash
docker compose up
```

This runs the app in the production environment, as a reviewer would see it. Logs:

```bash
docker compose logs -f web worker
```

## Without Docker

You need the Ruby version from `.ruby-version` and a running PostgreSQL. The connection comes from `DB_HOST`, `DB_USERNAME` and `DB_PASSWORD`, which default to `localhost`, your system user and no password.

```bash
bundle install
bin/rails db:prepare
bin/rails server
```

Start the job worker in a second terminal:

```bash
bin/jobs
```

The reminder scan is only scheduled in production. In development, run it yourself:

```bash
bin/rails runner BorrowingReminderScanJob.perform_now
```

## Tests and Lint

```bash
bundle exec rspec
bin/rubocop
```

Both must pass before a commit. CI runs both on every push, plus Brakeman and bundler-audit.

## Changing the API

The request specs in `spec/requests/api/` are the API contract. Rswag turns them into `swagger/v1/swagger.json`, which Swagger UI serves at `/api-docs`. Shared shapes live in `spec/swagger/schemas/`.

After you change a request spec, regenerate the file:

```bash
bundle exec rake rswag:specs:swaggerize
```

Commit the spec, the code and `swagger/v1/swagger.json` together.
