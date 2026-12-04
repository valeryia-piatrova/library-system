# Library Management System API

## Description

The library management system helps care for the collection and the people who borrow from it. Each **Book** is either available or borrowed.

When a **Reader** checks out an available **Book**, a **Borrowing** begins and is due 30 days later. Returning the **Book** closes the **Borrowing** and makes the copy available again.

I decided to add a few simple business rules to make the app feel more like a real library management system. A **Reader** can have no more than five active **Borrowings**. If any **Borrowing** is overdue, the **Reader** must return it before checking out another **Book**. Staff can review each reader's borrowing history, including active and overdue loans.

Each **Borrowing** remains part of its **Book**'s circulation history. A **Book** can be deleted even after it has been borrowed. PaperTrail keeps versions of both the deleted **Book** and its **Borrowings**, preserving the circulation history.

Each day, the system prepares one reminder per **Reader** for books due today or in three days.

[docs/architecture.md](docs/architecture.md) covers the technical details.

## Quick Start


```bash
docker compose up
```

Compose starts PostgreSQL, prepares the app and queue databases, then runs the web server and a Solid Queue worker. The health check is at [http://localhost:3000/up](http://localhost:3000/up)

### API

[Swagger UI](http://localhost:3000/api-docs) lists every endpoint with its parameters and response bodies.
## Development

```bash
bundle exec rspec
bin/rubocop
```

[docs/development.md](docs/development.md) explains how to run the app without Docker and other development details.
