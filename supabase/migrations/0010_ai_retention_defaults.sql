alter table public.ai_extractions
  alter column requested_by set default auth.uid();

-- Existing RLS still requires requested_by = auth.uid(); the default lets
-- authenticated Edge Function writes omit the user ID safely.
