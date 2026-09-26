# luvu Agent evals

M13 ships a small golden-scenario harness for regression testing the household-aware Agent.

## What it checks

- intended shared-life action kind
- ambiguity / clarification behavior
- no autonomous execution claims
- maximum action count
- response latency
- semantic-memory usage count

The harness intentionally does **not** grade subjective relationship advice or emotional interpretation. luvu is a coordination product.

## Run against a real signed-in household

Provide:

```bash
export SUPABASE_URL="https://<project>.supabase.co"
export SUPABASE_PUBLISHABLE_KEY="sb_publishable_..."
export EVAL_ACCESS_TOKEN="<current Supabase user access token>"
export EVAL_HOUSEHOLD_ID="<household UUID>"
export EVAL_TIME_ZONE="America/Chicago"

deno run --allow-net --allow-env --allow-read --allow-write supabase/evals/run.ts
```

Output is written to `luvu-eval-report.json`.

## Important

Each case creates a private Agent thread. It does not automatically confirm proposed actions, so the harness must not create tasks/plans/commitments.

Before changing prompts, models, retrieval scoring, or memory rules, compare a new run against the prior report.
