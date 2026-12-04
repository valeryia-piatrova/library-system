# Architecture

How the API is put together and why.

## Data Model


Each **Borrowing** belongs to one **Reader** and one **Book**. A **Book** and a **Reader** can each have many **Borrowings** over time.

```mermaid
erDiagram
    READERS ||--o{ BORROWINGS : has
    BOOKS ||--o{ BORROWINGS : records

    READERS {
        bigint id PK
        integer card_number UK
        string name
        string email UK
    }
    BOOKS {
        bigint id PK
        integer serial_number UK
        string title
        string author
        string status
    }
    BORROWINGS {
        bigint id PK
        bigint reader_id FK
        bigint book_id FK
        datetime borrowed_at
        datetime due_at
        datetime returned_at "nullable while active"
    }
    VERSIONS {
        bigint id PK
        string item_type
        bigint item_id
        string event
        text object
        text object_changes
    }
```


## Versions

Versions are recorded with [PaperTrail](https://github.com/paper-trail-gem/paper_trail).

A **Book** can be removed from the catalogue, but its history should remain available. PaperTrail records the **Book** and its **Borrowings** before deletion, preserving their details without custom versioning logic.


## Locking


If two **Readers** try to borrow the same **Book** at once, the **Book** lock queues the second request. If one **Reader** tries to borrow two different **Books** at the same time, each request locks a different **Book**, but both requests must lock the same **Reader**. This makes the limit check run one request at a time.



## Serialization

Responses are built with [Panko](https://panko.dev).

Its published benchmarks show it several times faster than ActiveModel::Serializers and the gap grows with the size of the collection.

## API

The OpenAPI document is generated from request specs with [Rswag](https://github.com/rswag/rswag).

The specs describe each endpoint, its parameters, and its response schemas and also exercise the API. Generating the OpenAPI schema from these specs keeps the API documentation up to date with the behavior they verify.


## Pagination

PostgreSQL reads the next 100 rows from the unique index, so a page deep in the catalogue costs the same as the first one. With `OFFSET`, a **Book** added or deleted between requests would shift every later page. On a test catalogue of 100,000 **Books** a page is 12 KB and takes about 2 ms, while the whole list was 12 MB and 1.2 s.

## Reminders

There are two ways to schedule reminders: enqueue individual Jobs directly with `.perform_later` or a daily Scanner. A **Reader** may have several **Borrowings** due on the same day. They should be combined into one email. So, a decision is to use a daily Scanner. At 9:00 the Cron Job finds active **Borrowings** due today or in three days, groups them by **Reader** and queues one Job per **Reader**.

### Edge Cases

1. The scan does not run on the intended day.
2. The scan queues Jobs for some **Readers**, then fails. On retry, it should continue with the remaining **Readers** instead of starting over. This is safe retry for the Scanner.

3. The **Reader** Job also needs safe retries. This is the same problem as for the Scanner: a retry should not repeat work that has already completed.
4. The **Reader** returns a **Book** after the scan but before the email is sent. The Job must check the **Borrowing**’s current state before sending.

### Solutions

| Approach | Reliability | Complexity |
|---|---|---|
| Rails Jobs | The Scanner finds due **Borrowings** and queues **Reader** Jobs. No delivery state is stored. Missed work and duplicate processing are possible. | Low |
| Boolean flags |  Store a sent flag for each reminder type. The Scanner skips reminders already marked as sent. This gives the application a simple record of progress without storing a send timestamp. | Medium |
| Outbox | Store each email in a separate table with its status and errors. Jobs send pending records, so the application can track the delivery queue and resume processing after a failure. | High |
| Provider idempotency key |  Pass the same key on every retry of the same email. A provider that supports idempotency will not send that email twice. Prevents duplicate sends when the provider supports it. Depends on the provider. | Low|

There is no single best choice. With time, an outbox gives the application durable delivery state and better recovery. With less time, Boolean flags are a middle ground. For this home assignment, I chose the Boolean flags option.
