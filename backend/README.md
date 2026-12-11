# Backend foundation (review only)
PostgreSQL + Supabase Auth proposed. Apply migration only to a disposable development project first. No production project, keys, or participant data are included.
The migration establishes normalized circuits, seasons, anglers, event eligibility, rule versions, entries, ten ranked selections, results and scoring runs. Big Bass is stored in integer ounces. One entry per participant per event is an initial design decision; private leagues and multiple entries are future extensions.
All client writes except own profile are denied. Do not grant direct write privileges to roster or scores. Implement an atomic submission RPC with authenticated user identity, server timestamp, tournament row lock, eligibility and exactly ten distinct picks before enabling entries. Score publication must be privileged and versioned. Add immutable rule versions and official result revisions before production.
## Setup
Create a development Supabase project; enable email verification, configure exact allowed callback URLs, rate limits and recovery email. Apply migration in SQL editor or CLI. Configure only project URL and publishable key in frontend; never use service-role key in browser. Registration preview deliberately does not collect credentials.
## Verification gate
Run SQL against disposable Supabase, test anonymous/owner/other-user access and denied score/entry mutations, test signup verification and recovery, then load test deadline submissions. No tests executed yet.
Existing public demo stays unchanged. No historical proprietary scoring logic included. No real accounts or prizes until review.
