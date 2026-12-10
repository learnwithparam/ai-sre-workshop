# 04 Open one request

## 1. Hook & Goal

**The problem:** The agent says "the database is slow" and sounds sure. You have no way to check. Maybe it read the right rows. Maybe it made up a smooth story. You approve, and nothing gets better.

**Your goal:** You can list the worst requests first, then open one and read its waterfall.

A rate tells you something is wrong. One trace tells you where. The agent must cite trace ids, so each claim it makes is a request you can open and check.

Complementary materials:

- Docs: [Traces](https://opentelemetry.io/docs/concepts/signals/traces/). Parent and child spans, and how a waterfall is drawn.
- Docs: [Search in ClickStack](https://clickhouse.com/docs/use-cases/observability/clickstack/search). How to find one trace and open its waterfall.
- Guide: [Building effective agents](https://www.anthropic.com/engineering/building-effective-agents). Why an agent's work needs checks it cannot skip.

## 2. Picture & Mental Model

<!-- canvas -->
![Open one request to prove the cause.](../images/canvas/open-one-request-to-prove-the-cause.svg)


> **Shows:** the worst requests, opened as a waterfall.
Step through [Open one request to prove the cause](https://canvas.learnwithparam.com/case.html#aisre/11) one part at a time.
<!-- /canvas -->

A claim must come with proof you can open:

1. **Pick the worst requests.** Failed first, then the slowest.
2. **Read one waterfall.** Find the span that holds the time.
3. **Cite the ids.** The agent's proposal lists the trace ids behind it.
4. **Check every id.** The server looks each one up before it stores the plan.

| Piece | What it shows | Why you check it |
|---|---|---|
| `trace_id` | One request, from start to end | The agent cites it as proof |
| Waterfall | Each span as a bar, with its parent | A long bar under a short parent holds the time |
| `StatusCode` | Good or failed | Failed spans sort first |
| `Duration` | How long a span took | The slowest come next |

## 3. Hands-On Steps

You finished [Find what changed](03-event-deltas.md). You edit `workshop/exercises/04-trace-graph.sql`.

### Step 1: Fill in the TODO

Open `workshop/exercises/04-trace-graph.sql`. Find this line:

```sql
ORDER BY TODO
```

You want two keys. First, failed spans come before good ones. Then, the slowest come first. The status is in `StatusCode` and the time is in `Duration`.

```bash
make exercise N=4
```

Expect: `match: sample_error_traces returns the same N row(s) as the solution`, where N is the number of traces.

**Verify:** the check prints `match:`. Each row has a `trace_id` you can open.

**Fix if stuck:** If the check prints `differ:`, the answer is the `sample_error_traces` block in [workshop/04-trace-graph.sql](../../workshop/04-trace-graph.sql).

### Step 2: Read a waterfall

Copy one trace id. In HyperDX, search for it and open the **Trace** tab. Each bar is one span. A long bar under a short parent is where the time went.

![A HyperDX trace for POST /api/subscribe that takes about one second, with a long SELECT span inside it.](../../evidence/screens/hyperdx-trace.png)

> **Shows:** a trace of POST /api/subscribe that takes about one second. A long SELECT span sits inside it.

Read it from the top. `POST /api/subscribe` is the whole request, about one second. Under it, a `SELECT` span runs from about 100 ms to 950 ms. The `INSERT` after it is short. So the signup spends most of its time waiting on one query.

The agent reads the same tree with `get_trace_waterfall` in [workshop/04-trace-graph.sql](../../workshop/04-trace-graph.sql).

**Expect:** you can name the span that holds most of the time.

**Fix if stuck:** If the trace is not found, copy the whole id and set the time range to the last hour.

### Step 3: See how ids are checked

Open the `trace_window` block in the same file. When the agent proposes a fix, sre-control runs it for each cited id. The proposal is refused when:

- it cites no trace id at all,
- an id has no spans in ClickHouse,
- a trace started well before the incident opened,
- a trace never touched the service in the incident.

These checks run on the server. A prompt cannot turn them off.

**Expect:** you can name one reason a proposal is refused.

**Fix if stuck:** If you cannot name a reason, reread the four bullets above.

### Step 4: Use it

When a proposal passes, the approval page lists each trace id and says it was checked.

![The approval page for Roll back release: the root cause in the agent's words, six trace ids checked against ClickStack, and the blast radius.](../../evidence/screens/approval-pending.png)

> **Shows:** the approval page for Roll back release. It shows the root cause, the traces checked and the blast radius.

Open one of the ids in HyperDX. It shows the same slow `SELECT` you read in Step 2. That is what grounded means: a claim you can open and check yourself.

**Expect:** you open one of the ids in HyperDX and see the same slow `SELECT` span.

**Fix if stuck:** If no approval page exists yet, it appears in the live incident in the last lesson.

## 4. Code Pointer

- `workshop/exercises/04-trace-graph.sql` is the file you edit.
- `workshop/04-trace-graph.sql` holds the answer, `get_trace_waterfall` and `trace_window`.

## 5. Self-Check

**Question:** What does the server check before it stores a proposal?

**Answer:** It checks four things:

- The proposal cites a trace id.
- Each id has spans in ClickHouse.
- The trace started near the incident.
- It touched the service in the incident.

A prompt cannot turn these checks off.

You are done when:

- `make exercise N=4` prints `match:`.
- You opened one trace and found its slowest span.
- You can say what the server checks before it stores a proposal.

**Next:** [Measure the budget burn](05-slo-burn.md).
