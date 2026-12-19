-- User-supplied department and major options. Preserve existing selections and IDs.
with catalog(id,department,name) as (values
 ('hgu-01-1','글로벌리더십학부','무전공(전공 미선택)'),
 ('hgu-02-1','국제어문학부','국제지역학'),
 ('hgu-02-2','국제어문학부','영어'),
 ('hgu-03-1','경영경제학부','경영학'),
 ('hgu-03-2','경영경제학부','경제학'),
 ('hgu-03-3','경영경제학부','Global Management(GM)'),
 ('hgu-04-1','법학부','한국법'),
 ('hgu-04-2','법학부','US & International Law(UIL)'),
 ('hgu-05-1','커뮤니케이션학부','미디어커뮤니케이션학'),
 ('hgu-05-2','커뮤니케이션학부','공연영상학'),
 ('hgu-06-1','공간환경시스템공학부','건설공학'),
 ('hgu-06-2','공간환경시스템공학부','도시환경공학'),
 ('hgu-07-1','기계제어공학부','기계공학'),
 ('hgu-07-2','기계제어공학부','전자제어공학'),
 ('hgu-08-1','콘텐츠융합디자인학부','시각디자인'),
 ('hgu-08-2','콘텐츠융합디자인학부','제품디자인'),
 ('hgu-09-1','생명과학부','생명과학'),
 ('hgu-10-1','AI컴퓨터전자공학부','컴퓨터공학'),
 ('hgu-10-2','AI컴퓨터전자공학부','전자공학'),
 ('hgu-10-3','AI컴퓨터전자공학부','AI·컴퓨터공학심화'),
 ('hgu-10-4','AI컴퓨터전자공학부','전자공학심화'),
 ('hgu-10-5','AI컴퓨터전자공학부','Information Technology(IT)'),
 ('hgu-11-1','상담심리사회복지학부','상담심리학'),
 ('hgu-11-2','상담심리사회복지학부','사회복지학'),
 ('hgu-12-1','AI융합학부','AI융합'),
 ('hgu-12-2','AI융합학부','데이터사이언스'),
 ('hgu-12-3','AI융합학부','Global Entrepreneurship(GE)'),
 ('hgu-13-1','창의융합교육원','글로벌융합'),
 ('hgu-13-2','창의융합교육원','글로벌한국학(한국어교육)'),
 ('hgu-13-3','창의융합교육원','글로벌한국학(한국언어문화)'),
 ('hgu-13-4','창의융합교육원','학생설계융합'),
 ('hgu-13-5','창의융합교육원','모듈형설계'),
 ('hgu-14-1','글로벌그린이노베이션학과','글로벌그린이노베이션')
)
insert into public.att_majors(id,data)
select c.id,jsonb_build_object('id',c.id,'department',c.department,'name',c.name,'isActive',true,'source','사용자 제공 학부별 전공 목록')
from catalog c
where not exists (
 select 1 from public.att_majors m
 where m.data->>'department'=c.department and m.data->>'name'=c.name
)
order by c.id
on conflict(id) do nothing;
