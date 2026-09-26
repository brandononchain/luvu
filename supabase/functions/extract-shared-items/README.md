# extract-shared-items

Authenticated Supabase Edge Function that converts intentional text into **proposals**.

## Secrets

Set these in the Supabase project:

- `OPENAI_API_KEY`
- `OPENAI_EXTRACTION_MODEL` (optional; defaults to `gpt-5.6-luna`)

Never expose `OPENAI_API_KEY` to the iOS target.

## Contract

Request:

```json
{
  "householdID": "uuid",
  "sourceText": "Pick up Ava at 4, groceries after",
  "timeZone": "America/Chicago"
}
```

Response:

```json
{
  "proposals": []
}
```

Each extracted field includes:
- value
- confidence
- requiresConfirmation

This function does not create shared_items. Confirmation remains a separate canonical write.
