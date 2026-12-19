-- Keep request and file UUIDs stable. Existing privileged profiles require explicit UID mapping.
alter table public.att_profiles drop constraint if exists att_profiles_id_fkey;
alter table public.att_profiles add column if not exists firebase_uid text unique;
create unique index if not exists att_profile_email_lower on public.att_profiles(lower(email));
drop trigger if exists att_auth_user on auth.users;

create table if not exists public.att_signup_data(
 firebase_uid text primary key, enrollment jsonb not null, created_at timestamptz default now()
);
alter table public.att_signup_data enable row level security;
revoke all on public.att_signup_data from public,anon,authenticated;
grant all on public.att_signup_data to service_role;

-- Only attendance-api may issue signed URLs after verifying the Firebase identity.
drop policy if exists att_upload on storage.objects;
drop policy if exists att_read on storage.objects;
drop policy if exists att_delete on storage.objects;
create or replace function public.att_firebase_file_visible(k text,u uuid)
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from att_requests where att_reference(document,k) and att_can_read(document,u));
$$;
revoke all on function public.att_firebase_file_visible(text,uuid) from public,anon,authenticated;
grant execute on function public.att_firebase_file_visible(text,uuid) to service_role;
