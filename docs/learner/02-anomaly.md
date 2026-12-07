# 02 Spot an odd minute

## 1. Hook & Goal

**The problem:** A team sets an alert: page when there are more than 50 errors a minute. At night, traffic is low, so half the signups can fail and nobody is paged. In the day, a busy minute pages them for nothing. The count was the wrong signal.

**Your goal:** You can turn spans into one row per time bucket, with requests, errors and the error rate.

A count of errors grows when traffic grows. A rate does not. So the question is not "how many errors". It is "what share of requests failed in each small window".

Complementary materials:

- Book: [Monitoring distributed systems](https://sre.google/sre-book/monitoring-distributed-systems/). The four golden signals, and why errors and time come first.
- Docs: [Incremental materialized views](https://clickhouse.com/docs/materialized-view/incremental-materialized-view). How the lab keeps a rate per minute ready before anyone asks.
- Docs: [toStartOfInterval](https://clickhouse.com/docs/sql-reference/functions/date-time-functions#tostartofinterval). How a query cuts time into buckets.

## 2. Picture & Mental Model

<!-- canvas -->
![Spot a minute that is not normal.](../images/canvas/spot-a-minute-that-is-not-normal.svg)

> **Shows:** a detector that measures the error rate every 10 seconds.

Step through [Spot a minute that is not normal](https://canvas.learnwithparam.com/case.html#aisre/9) one part at a time.
<!-- /canvas -->

The lab does it with rates:

1. **Cut time into buckets.** In each one, divide errors by requests.
2. **Learn what normal looks like.** Older buckets give a mean and a spread.
3. **Test the last minute.** It must pass the mean plus three sigma, and sit at least 5 points over the mean.
4. **Open an incident.** The detector runs every 10 seconds and opens one when both tests fail.

| Piece | What it shows | Why you check it |
|---|---|---|
| Error rate | Errors divided by requests in one bucket | It is fair when traffic is busy or quiet |
| Mean and sigma | What normal looks like in older buckets | They set the bound |
| Bound | The mean plus three sigma | The last minute must pass it |
| Floor | At least 5 points over the mean | One failed signup must not open an incident |

## 3. Hands-On Steps

You finished [Read the raw data](01-substrate.md). You edit `workshop/exercises/02-anomaly.sql`.

### Step 1: Fill in the TODO

Open `workshop/exercises/02-anomaly.sql`. Find this line:

```sql
round(TODO, 4) AS error_rate,
```

The two lines before it already name `requests` and `errors`. The error rate is errors divided by requests. ClickHouse lets you use a name from the same `SELECT`.

```bash
make exercise N=2
```

Expect: `match: service_timeseries returns the same N row(s) as the solution`, where N is the number of buckets.

**Verify:** the check prints `match:`. Each row is one bucket, oldest first.

**Fix if stuck:** If the check prints `differ:`, the answer is the `service_timeseries` block in [workshop/02-anomaly.sql](../../workshop/02-anomaly.sql).

### Step 2: See the buckets on screen

Go back to HyperDX Search on the Traces source. The bar chart is the same idea as your query. Each bar is a bucket of time.

![HyperDX Search on the Traces source, with a bar chart of spans over time where some bars have red tops for failed spans.](../../evidence/screens/hyperdx-traces.png)

> **Shows:** HyperDX Search on the Traces source. A bar chart counts spans over time, and failed spans have red tops.

A red top is the errors in that bucket. A tall bar with a thin red top is a busy, healthy bucket. A short bar that is half red is a quiet bucket in trouble. Your rate tells those two apart. The bar height alone does not.

**Expect:** you can point at a bar and say if its rate is high or low.

**Fix if stuck:** If you see no chart, set the time range to the last hour.

### Step 3: Read how the detector decides

The detector uses this same rate. Open the `analyze_service_anomalies` block in [workshop/02-anomaly.sql](../../workshop/02-anomaly.sql) and find these parts:

- `baseline_mean` and `baseline_sigma` come from the buckets before the last minute.
- `bound` is the mean plus three sigma.
- `anomalous` is true only when the last minute is over the bound and also `min_delta` over the mean.

The floor matters. A service with no errors at all has a sigma of zero. Without the floor, one failed signup would open an incident.

The band also leaves out the minutes of past incidents. If it did not, one bad hour would teach the detector that errors are normal.

**Expect:** you can say why a quiet service needs the floor.

**Fix if stuck:** If the floor is unclear, read the `min_delta` line in `analyze_service_anomalies`.

### Step 4: Use it

Open AI SRE Control at http://localhost:8090. Each incident states what the detector saw, in the words of this lesson.

![The Incidents list: an open incident for subscription-backend at an 11 percent error rate, above its 3 sigma bound of 0.0 percent, with a mean of 0.0 percent over 40 clean 10 second buckets.](../../evidence/screens/console-incidents.png)

> **Shows:** the Incidents list. One incident is open for subscription-backend, and older ones are resolved.

Read the open one: an 11 percent error rate, a bound of 0.0 percent, and a mean over 40 clean buckets. "Clean" means the buckets of past incidents were left out.

**Expect:** you read the open incident as an 11 percent error rate, a bound of 0.0 percent and a mean over 40 clean buckets.

**Fix if stuck:** If no incident is open, the fake users may be healthy. That is fine, older incidents still show.

## 4. Code Pointer

- `workshop/exercises/02-anomaly.sql` is the file you edit.
- `workshop/02-anomaly.sql` holds the answer.

## 5. Self-Check

**Question:** Why does the detector need a floor over the mean?

**Answer:** A service with no errors has a sigma of zero. Without the floor, one failed signup would open an incident. A rate is fair across busy and quiet times, and the three sigma band says how far is too far.

You are done when:

- `make exercise N=2` prints `match:`.
- You can name the two tests the last minute must fail.
- You can read an incident line and say what the mean, the bound and the buckets mean.

**Next:** [Find what changed](03-event-deltas.md).
