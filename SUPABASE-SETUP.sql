-- ============================================================================
-- Destiny Helper — Supabase setup. Run this ONCE in Supabase Dashboard > SQL Editor.
-- (It is safe to run again; nothing is deleted.)
-- ============================================================================

-- 1) Attachment storage bucket (50 MB per file)
insert into storage.buckets (id, name, public, file_size_limit)
values ('destiny-attachments', 'destiny-attachments', true, 52428800)
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit;

drop policy if exists "Destiny Helper attachment uploads" on storage.objects;
create policy "Destiny Helper attachment uploads"
on storage.objects for insert to anon, authenticated
with check (bucket_id = 'destiny-attachments');

-- 2) One table that holds every portal document (students, exams, submissions, chat, ...)
create table if not exists public.docs (
  path       text primary key,                 -- e.g. students/jane-doe/chat/m1
  coll       text not null,                    -- e.g. students/jane-doe/chat
  cg         text not null,                    -- last collection name, e.g. chat
  id         text not null,                    -- document id
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
create index if not exists docs_coll_idx on public.docs (coll);
create index if not exists docs_cg_idx   on public.docs (cg);

-- 3) Access policy (the portal uses the publishable key without a Supabase user login)
alter table public.docs enable row level security;
drop policy if exists "Destiny Helper docs access" on public.docs;
create policy "Destiny Helper docs access" on public.docs
  for all to anon, authenticated using (true) with check (true);

-- 4) Deep-merge helper (same behaviour as Firestore setDoc merge / updateDoc)
create or replace function public.dh_merge(a jsonb, b jsonb) returns jsonb
language plpgsql immutable as $$
declare k text; v jsonb; r jsonb;
begin
  if jsonb_typeof(b) is distinct from 'object' then return b; end if;
  if jsonb_typeof(a) is distinct from 'object' then r := '{}'::jsonb; else r := a; end if;
  for k, v in select key, value from jsonb_each(b) loop
    if v = '{"__dh_delete__": true}'::jsonb then
      r := r - k;
    elsif jsonb_typeof(v) = 'object' and jsonb_typeof(r -> k) = 'object' then
      r := jsonb_set(r, array[k], public.dh_merge(r -> k, v));
    elsif jsonb_typeof(v) = 'object' then
      r := jsonb_set(r, array[k], public.dh_merge('{}'::jsonb, v));
    else
      r := jsonb_set(r, array[k], v);
    end if;
  end loop;
  return r;
end $$;

-- 5) All writes go through one function so a batch is atomic
create or replace function public.dh_apply(ops jsonb) returns void
language plpgsql as $$
declare o jsonb; n int;
begin
  for o in select value from jsonb_array_elements(ops) loop
    if o->>'op' = 'set' then
      insert into public.docs (path, coll, cg, id, data, updated_at)
      values (o->>'path', o->>'coll', o->>'cg', o->>'id', coalesce(o->'data','{}'::jsonb), now())
      on conflict (path) do update set data = excluded.data, updated_at = now();
    elsif o->>'op' = 'merge' then
      insert into public.docs (path, coll, cg, id, data, updated_at)
      values (o->>'path', o->>'coll', o->>'cg', o->>'id', public.dh_merge('{}'::jsonb, coalesce(o->'data','{}'::jsonb)), now())
      on conflict (path) do update set data = public.dh_merge(public.docs.data, coalesce(o->'data','{}'::jsonb)), updated_at = now();
    elsif o->>'op' = 'update' then
      update public.docs set data = public.dh_merge(data, coalesce(o->'data','{}'::jsonb)), updated_at = now()
      where path = o->>'path';
      get diagnostics n = row_count;
      if n = 0 then raise exception 'not-found: %', o->>'path'; end if;
    elsif o->>'op' = 'delete' then
      delete from public.docs where path = o->>'path';
    end if;
  end loop;
end $$;

grant execute on function public.dh_apply(jsonb) to anon, authenticated;
grant execute on function public.dh_merge(jsonb, jsonb) to anon, authenticated;

-- 5b) Optional: cap realtime row payloads aren't needed; keep default replica identity.

-- 6) Live updates (Realtime) for the docs table
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'docs') then
    alter publication supabase_realtime add table public.docs;
  end if;
end $$;
