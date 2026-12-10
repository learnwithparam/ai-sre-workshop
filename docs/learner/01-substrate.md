# 01 Read the raw data

## 1. Hook & Goal

**The problem:** A signup feels slow. You open the logs of the signup app and scroll. The slow part is in the Go service, so its logs live somewhere else. You never see both at once, and you cannot count anything.

**Your goal:** You can say which services report, how many spans each sends, and how many of those spans failed.

The agent can only find a cause that is in the data. So before you trust it, look at what the data holds. Every span the app sends lands in one ClickHouse table, `otel_traces`.

Complementary materials:

- Docs: [Traces](https://opentelemetry.io/docs/concepts/signals/traces/). What a span is, and how spans make up one trace.
- Docs: [MergeTree](https://clickhouse.com/docs/engines/table-engines/mergetree-family/mergetree). Why a table sorted by service and time reads one service fast.
- Docs: [Aggregate function combinators](https://clickhouse.com/docs/sql-reference/aggregate-functions/combinators). How `countIf` counts only the rows you want.

## 2. Picture & Mental Model

<!-- canvas -->
![Read the raw spans before you trust an agent.](../images/canvas/read-the-raw-spans-before-you-trust-an-agent.svg)

Step through [Read the raw spans before you trust an agent](https://canvas.learnwithparam.com/case.html#aisre/8) one part at a time.
<!-- /canvas -->

> **Shows:** one place that holds every signal.

In this lab, both services send to one place:

1. **Each service sends spans.** A span is one small job, such as a database insert.
2. **One table per signal.** Spans go to `otel_traces`, log lines go to `otel_logs`.
3. **One query answers the question.** Group the spans by service and count.

| Piece | What it shows | Why you check it |
|---|---|---|
| `otel_traces` | One row for each span | It is where the agent reads spans |
| `otel_logs` | One row for each log line | It holds the text of an error |
| `ServiceName` | Which service sent the span | You group by it |
| `StatusCode` | `Unset` for a good span and `Error` for a failed one | It marks the failed spans you count |

## 3. Hands-On Steps

The stack is up from [Set up the lab](00-setup.md), and you made at least one signup. You edit one file: `workshop/exercises/01-substrate.sql`.

### Step 1: See the spans

Open HyperDX at http://localhost:8080 and choose **Search**. Pick the **Traces** source. Each row is one span: one piece of work inside a request.

![HyperDX Search on the Traces source for subscription-backend, with a bar chart of spans over time and a table of spans such as POST /api/subscribe and INSERT.](../../evidence/screens/hyperdx-traces.png)

> **Shows:** HyperDX Search on the Traces source. A bar chart counts spans over time, and failed spans have red tops.

Read the screen from the top:

- The search box filters on `ServiceName`. The signup app reports as `subscription-backend`.
- The bar chart counts spans over time. A red top on a bar means some spans failed.
- Each row names one span, such as `POST /api/subscribe` or `INSERT`. A request is one span with smaller ones inside it.
- The **StatusCode** column says `Unset` for a good span and `Error` for a failed one.

**Expect:** you can find a `POST /api/subscribe` span from your own signup.

**Fix if stuck:** If you find no `POST /api/subscribe` span, make a signup again and reload Search.

### Step 2: Run the check first

```bash
make exercise N=1
```

Expect: `01-substrate.sql: the TODO in list_services is still there`.

That failure is on purpose. It shows you which file to open.

**Verify:** the check names `list_services`, the query you finish next.

**Fix if stuck:** If the check prints nothing, run `make ps` and check ClickHouse is healthy.

### Step 3: Fill in the TODO

Open `workshop/exercises/01-substrate.sql`. Find this line:

```sql
countIf(TODO) AS error_spans,
```

`countIf` counts only the rows where its condition is true. Write the condition that marks a failed span. Use the **StatusCode** column you saw in HyperDX.

Run the check again.

```bash
make exercise N=1
```

Expect: `match: list_services returns the same N row(s) as the solution`, where N is the number of services.

**Verify:** the check prints `match:`. Your query runs as the same read only user the agent uses.

**Fix if stuck:** If the check prints `differ:`, compare the `yours:` row with the `solution:` row. The answer is the `list_services` block in [workshop/01-substrate.sql](../../workshop/01-substrate.sql).

### Step 4: Use it

Your query also lists the releases each service runs. Look at the `releases` column for `subscription-backend`. Today it says `v1`. In the live incident, `v2` shows up next to it, and that is the first clue.

The same file has two more blocks the agent uses. `list_tables` shows how big each table is. `latency_percentiles` shows how slow each endpoint is.

**Expect:** you see `v1` in the `releases` column for `subscription-backend`.

**Fix if stuck:** If `releases` shows nothing, check that the signup app ran after a release tag was set.

## 4. Code Pointer

- `workshop/exercises/01-substrate.sql` is the file you edit.
- `workshop/01-substrate.sql` holds the answer.

## 5. Self-Check

**Question:** What does one row of `list_services` mean?

**Answer:** One row is one service. It says how many spans the service sent, how many failed, and which releases it runs. One table holds every span, sorted by service and then time, so a query about one service reads a small part.

You are done when:

- HyperDX shows spans for `subscription-backend`, each with a StatusCode.
- `make exercise N=1` prints `match:`.
- You can say what one row of `list_services` means.

**Next:** [Spot an odd minute](02-anomaly.md).
