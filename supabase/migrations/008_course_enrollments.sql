begin;
create table if not exists public.att_enrollments(
 id uuid primary key default gen_random_uuid(),
 student_id uuid not null references public.att_profiles(id),
 professor_id uuid not null references public.att_profiles(id),
 course_id text not null references public.att_courses(id) on delete cascade,
 status text not null default '승인 대기' check(status in ('승인 대기','등록 완료','반려')),
 at timestamptz not null default now(), decided_at timestamptz
);
create index if not exists att_enrollments_student on public.att_enrollments(student_id);
create index if not exists att_enrollments_professor on public.att_enrollments(professor_id);
create index if not exists att_enrollments_course on public.att_enrollments(course_id);
alter table public.att_enrollments enable row level security;
revoke all on public.att_enrollments from public,anon,authenticated;
grant select on public.att_enrollments to service_role;

create or replace function public.att_enroll(p_actor uuid,p_course text,p_entry uuid,p_approve boolean)
returns jsonb language plpgsql security definer set search_path=public as $$
declare actor att_profiles; course att_courses; entry att_enrollments;
begin
 select * into actor from att_profiles where id=p_actor and email_verified and account_status='활성';
 if not found then raise exception '활성 계정이 필요합니다.';end if;
 if p_entry is null then
  if not ('student'=any(actor.roles)) or p_course is null then raise exception '학생 계정으로 수강 등록을 요청하세요.';end if;
  -- Serialize a student's requests across sections.
  perform pg_advisory_xact_lock(hashtextextended('enrollment:'||p_actor::text,0));
 else
  if not ('professor'=any(actor.roles)) or p_approve is null then raise exception '강의 담당 교수의 승인 또는 반려가 필요합니다.';end if;
  select * into entry from att_enrollments where id=p_entry and professor_id=p_actor and status='승인 대기';
  if not found then raise exception '이 교수님이 처리할 수 있는 대기 요청이 아닙니다.';end if;
  p_course:=entry.course_id;
 end if;
 select c.* into course from att_courses c join att_profiles p on p.id=c.professor_id
 where c.id=p_course and 'professor'=any(p.roles) and p.account_status='활성' and p.email_verified
 and c.data->>'registrationStatus' in ('공식 데이터 등록 완료','등록 승인 완료','교수님 직접 등록')
 and c.data->>'isActive' is distinct from 'false' and c.data->>'deleted' is distinct from 'true' for share of c;
 if not found then raise exception '현재 등록할 수 없는 수업입니다.';end if;
 if p_entry is null then
  if exists(select 1 from att_enrollments e join att_courses c on c.id=e.course_id and c.professor_id=e.professor_id
    where e.student_id=p_actor and e.status<>'반려' and c.data->>'isActive' is distinct from 'false'
    and c.data->>'deleted' is distinct from 'true' and c.data->>'registrationStatus' in ('공식 데이터 등록 완료','등록 승인 완료','교수님 직접 등록')
    and upper(trim(c.data->>'code'))=upper(trim(course.data->>'code'))
    and c.data->>'year'=course.data->>'year' and c.data->>'semester'=course.data->>'semester')
  then raise exception '이 학기 같은 과목의 다른 분반을 포함해 이미 요청하거나 등록했습니다.';end if;
  insert into att_enrollments(student_id,professor_id,course_id) values(p_actor,course.professor_id,p_course) returning * into entry;
 else
  if course.professor_id<>p_actor then raise exception '수업 담당자가 변경됐습니다.';end if;
  update att_enrollments set status=case when p_approve then '등록 완료' else '반려' end,decided_at=now()
  where id=p_entry and professor_id=p_actor and status='승인 대기' returning * into entry;
  if not found then raise exception '이미 처리된 요청입니다.';end if;
 end if;
 return jsonb_build_object('id',entry.id,'status',entry.status);
end $$;
revoke all on function public.att_enroll(uuid,text,uuid,boolean) from public,anon,authenticated;
grant execute on function public.att_enroll(uuid,text,uuid,boolean) to service_role;
commit;
