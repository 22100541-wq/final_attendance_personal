do $$
declare s uuid:=gen_random_uuid(); p uuid:=gen_random_uuid(); other uuid:=gen_random_uuid(); a text:=gen_random_uuid()::text; b text:=gen_random_uuid()::text; r uuid; result jsonb;
begin
 begin
  insert into att_profiles(id,email,email_verified,roles,account_status)
    values (s,s||'@example.invalid',true,array['student'],'활성'),(p,p||'@example.invalid',true,array['professor'],'활성'),(other,other||'@example.invalid',true,array['professor'],'활성');
  insert into att_courses(id,professor_id,data)
   select x,p,jsonb_build_object('id',x,'code',a,'section',x,'isActive',true,'registrationStatus','교수님 직접 등록','year','2026','semester','2학기') from unnest(array[a,b]) x;
  r:=(att_enroll(s,a,null,null)->>'id')::uuid;
  begin perform att_enroll(s,b,null,null);raise exception sqlstate 'Z9992' using message='duplicate allowed';
  exception when raise_exception then if sqlerrm not like '%이미 요청%' then raise;end if;end;
  begin perform att_enroll(other,null,r,true);raise exception sqlstate 'Z9993' using message='wrong professor allowed';
  exception when raise_exception then if sqlerrm not like '%대기 요청%' then raise;end if;end;
  if att_enroll(p,null,r,false)->>'status'<>'반려' then raise exception 'reject failed';end if;
  r:=(att_enroll(s,b,null,null)->>'id')::uuid;
  result:=att_enroll(p,null,r,true);
  if result->>'status'<>'등록 완료' or (select count(*) from att_enrollments where student_id=s and status='등록 완료')<>1 then raise exception 'approval failed';end if;
  begin perform att_enroll(p,null,r,false);raise exception sqlstate 'Z9994' using message='double decision allowed';
  exception when raise_exception then if sqlerrm not like '%대기 요청%' then raise;end if;end;
  raise exception sqlstate 'Z9991' using message='undo fixtures';
 exception when sqlstate 'Z9991' then null;end;
 if exists(select from att_profiles where id=s) then raise exception 'fixture rollback failed'; end if;
end $$;
select 'passed' as request_duplicate_wrong_owner_reject_retry_approve_rollback;