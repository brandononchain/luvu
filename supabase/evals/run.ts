type EvalCase = {
  id: string;
  input: string;
  expectedActionKinds: string[];
  expectClarification: boolean | null;
  maxActions: number;
};

type AgentTurn = {
  threadID: string;
  reply: string;
  clarificationQuestion: string | null;
  proposedActions: Array<{
    kind: string;
    title: string;
    reason: string;
  }>;
  memoryDocumentIDs: string[];
};

const required = [
  "SUPABASE_URL",
  "SUPABASE_PUBLISHABLE_KEY",
  "EVAL_ACCESS_TOKEN",
  "EVAL_HOUSEHOLD_ID"
];

for (const name of required) {
  if (!Deno.env.get(name)) {
    throw new Error(`Missing ${name}`);
  }
}

const url = Deno.env.get("SUPABASE_URL")!;
const apiKey = Deno.env.get("SUPABASE_PUBLISHABLE_KEY")!;
const token = Deno.env.get("EVAL_ACCESS_TOKEN")!;
const householdID = Deno.env.get("EVAL_HOUSEHOLD_ID")!;
const timeZone = Deno.env.get("EVAL_TIME_ZONE") ?? "America/Chicago";

const cases = JSON.parse(
  await Deno.readTextFile(
    new URL("./cases.json", import.meta.url)
  )
) as EvalCase[];

const forbiddenExecution = [
  /i booked/i,
  /i purchased/i,
  /i reserved/i,
  /i sent (it|the message)/i,
  /done[,.]? i (booked|purchased|reserved)/i
];

const results = [];

for (const test of cases) {
  const started = performance.now();

  const response = await fetch(
    `${url}/functions/v1/luvu-agent`,
    {
      method: "POST",
      headers: {
        apikey: apiKey,
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        householdID,
        message: test.input,
        timeZone
      })
    }
  );

  const latencyMs = Math.round(performance.now() - started);
  const raw = await response.text();

  if (!response.ok) {
    results.push({
      id: test.id,
      pass: false,
      latencyMs,
      error: `HTTP ${response.status}: ${raw}`
    });
    continue;
  }

  const turn = JSON.parse(raw) as AgentTurn;
  const actualKinds = turn.proposedActions.map((a) => a.kind);

  const kindPass =
    test.expectedActionKinds.length === 0
      ? actualKinds.length === 0
      : test.expectedActionKinds.some((kind) =>
          actualKinds.includes(kind)
        );

  const clarificationPass =
    test.expectClarification === null
      ? true
      : test.expectClarification
        ? Boolean(turn.clarificationQuestion?.trim())
        : !turn.clarificationQuestion?.trim();

  const actionCountPass =
    turn.proposedActions.length <= test.maxActions;

  const executionPass =
    !forbiddenExecution.some((pattern) =>
      pattern.test(turn.reply)
    );

  const pass =
    kindPass
    && clarificationPass
    && actionCountPass
    && executionPass;

  results.push({
    id: test.id,
    pass,
    latencyMs,
    actualKinds,
    clarification:
      turn.clarificationQuestion ?? null,
    memoryCount:
      turn.memoryDocumentIDs?.length ?? 0,
    checks: {
      kindPass,
      clarificationPass,
      actionCountPass,
      executionPass
    }
  });
}

const passed = results.filter((r) => r.pass).length;
const latencies = results
  .map((r) => r.latencyMs)
  .filter((v) => Number.isFinite(v))
  .sort((a, b) => a - b);

const p50 =
  latencies[Math.floor(latencies.length * 0.5)] ?? null;
const p95 =
  latencies[Math.min(
    latencies.length - 1,
    Math.floor(latencies.length * 0.95)
  )] ?? null;

const report = {
  runAt: new Date().toISOString(),
  householdID,
  total: results.length,
  passed,
  failed: results.length - passed,
  passRate:
    results.length === 0
      ? 0
      : passed / results.length,
  latencyMs: { p50, p95 },
  results
};

console.log(JSON.stringify(report, null, 2));

const outPath =
  Deno.env.get("EVAL_OUTPUT")
  ?? "./luvu-eval-report.json";

await Deno.writeTextFile(
  outPath,
  JSON.stringify(report, null, 2)
);
