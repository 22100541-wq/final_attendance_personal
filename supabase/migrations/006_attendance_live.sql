-- Additive upgrade for the deployed v7 schema. Keep Firebase UUIDs and existing storage policies.
alter table public.att_profiles add column if not exists firebase_uid text;
create unique index if not exists att_profiles_firebase_uid_unique on public.att_profiles(firebase_uid);
create table if not exists public.att_signup_data(
 firebase_uid text primary key, enrollment jsonb not null, created_at timestamptz default now()
);
create table if not exists public.att_submission_checks(
 fingerprint text primary key, actor_id uuid not null, request_id uuid not null,
 revision int not null, started_at timestamptz not null default now(),
 status text not null default 'pending', suspicious boolean, committed boolean not null default false
);
alter table public.att_signup_data enable row level security;
alter table public.att_submission_checks enable row level security;
revoke all on public.att_signup_data,public.att_submission_checks from public,anon,authenticated;
grant select,insert,update on public.att_signup_data,public.att_submission_checks to service_role;

create or replace function public.att_firebase_file_visible(k text,u uuid)
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from att_requests where att_reference(document,k) and att_can_read(document,u));
$$;

-- The receipt and the v7 submission (including notifications) commit together.
create or replace function public.att_submit_checked(p_actor uuid,p_key text,p_args jsonb)
returns jsonb language plpgsql security definer set search_path=public as $$
declare c att_submission_checks;
begin
 select * into c from att_submission_checks where fingerprint=p_key and actor_id=p_actor for update;
 if not found or c.revision<>(p_args->>'revision')::int or c.request_id<>(p_args->>'id')::uuid
    or p_actor::text<>p_args->>'studentId' then raise exception '신청 정보를 확인하세요.'; end if;
 if c.committed then return jsonb_build_object('ok',true,'duplicate',true); end if;
 if c.status='pending' and c.started_at>now()-interval '110 seconds' then raise exception '이미 제출 처리 중입니다.'; end if;
 perform att_commit_v3(p_actor,'submit',p_args||jsonb_build_object('evidenceSuspicious',c.suspicious));
 update att_submission_checks set committed=true,status=case when status='pending' then 'interrupted' else status end
 where fingerprint=p_key;
 return jsonb_build_object('ok',true);
end $$;
revoke all on function public.att_firebase_file_visible(text,uuid),public.att_submit_checked(uuid,text,jsonb) from public,anon,authenticated;
grant execute on function public.att_firebase_file_visible(text,uuid),public.att_submit_checked(uuid,text,jsonb) to service_role;
