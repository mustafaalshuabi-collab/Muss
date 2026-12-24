# Backend Setup (Supabase / PostgreSQL)

MUSS is fully usable offline with SQLite. When a backend is configured, Supabase (PostgreSQL + PostgREST + Auth + RLS) is the reference deployment. **No service-role key is ever embedded in the app.**

## 1. Create a Supabase project

1. Create a project and note the Project URL and anon publishable key.
2. In the app's Settings → Cloud Connection, enter the Project URL and sign in with a user account. Store only the user session token locally.
3. Configure the GitHub Actions secret `MUSS_BACKEND_URL` only if your CI integration tests target a dedicated test project.

## 2. PostgreSQL schema & row-level security

The schema mirrors `docs/DATABASE_SCHEMA.md`. Every tenant table has `organization_id uuid not null` and a composite primary key or unique idempotency constraint. Example policy template (run in Supabase SQL editor as the database owner):

```sql
alter table organizations enable row level security;
alter table journal_entries enable row level security;
alter table journal_lines enable row level security;
alter table documents enable row level security;
alter table outbox_events enable row level security;

-- Membership table drives tenant isolation
create table if not exists organization_members (
  organization_id uuid not null references organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null,
  primary key (organization_id, user_id)
);

create policy "tenant_select" on journal_entries for select to authenticated
  using (exists (
    select 1 from organization_members m
    where m.organization_id = journal_entries.organization_id
      and m.user_id = auth.uid()
  ));

create policy "tenant_insert" on journal_entries for insert to authenticated
  with check (exists (
    select 1 from organization_members m
    where m.organization_id = journal_entries.organization_id
      and m.user_id = auth.uid()
      and m.role in ('admin', 'accountant')
  ));

-- Posted entries are immutable at the database level
create or replace function prevent_posted_journal_mutation()
returns trigger language plpgsql as $$
begin
  if old.status = 'posted' then
    raise exception 'Posted journal entries are immutable; create a reversing entry';
  end if;
  return new;
end;
$$;

create trigger journal_entries_immutable
  before update or delete on journal_entries
  for each row execute function prevent_posted_journal_mutation();
```

Apply the same membership predicate to all tenant tables, plus role-specific policies for update/delete/export. Enable `unique (organization_id, idempotency_key)` on all posting tables to guarantee exactly-once semantics across retries.

## 3. Balance invariant

Add a deferred constraint trigger on `journal_lines` per `journal_entry_id`:

```sql
-- Pseudo-SQL intent: sum(debit_base) = sum(credit_base) and all amounts >= 0
-- Enforced in PostgreSQL with a constraint trigger at commit time.
```

The application enforces the same invariant in `JournalPostingService` before writing, in both online and offline modes.

## 4. Sync endpoint contract

Outbox events POST to `<SUPABASE_URL>/rest/v1/<entity>` with headers:

- `Authorization: Bearer <user_jwt>`
- `apikey: <anon_publishable_key>` (public identifier, not a secret)
- `Prefer: return=representation,resolution=merge-duplicates`
- `Idempotency-Key: <event.idempotencyKey>`

A `409 Conflict` or version mismatch creates a `sync_conflicts` row for manual review. Never overwrite remote financial rows automatically.
