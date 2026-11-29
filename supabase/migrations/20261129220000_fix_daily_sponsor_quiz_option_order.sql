-- Keep the sponsor quiz answer and the displayed choices in the same deterministic order.
-- The target is always the first item in the returned options array.
create or replace function public.start_daily_activity(p_activity_key text)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare
 v_uid uuid:=auth.uid(); v_start date; v_today date:=(now() at time zone 'utc')::date;
 v_day integer; v_key text; v_schedule_enabled boolean; v_activity_enabled boolean; v_ad_only boolean;
 v_attempt public.user_daily_activity_attempts; v_options text[]; v_target text;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 insert into public.user_daily_activity_state(user_id,cycle_start_date) values(v_uid,v_today) on conflict(user_id) do nothing;
 select cycle_start_date into v_start from public.user_daily_activity_state where user_id=v_uid for update;
 if v_today < v_start or v_today >= v_start+7 then
  update public.user_daily_activity_state set cycle_start_date=v_today,updated_at=now() where user_id=v_uid returning cycle_start_date into v_start;
 end if;
 v_day:=(v_today-v_start)+1;
 select s.activity_key,s.enabled,c.enabled,c.is_ad_only into v_key,v_schedule_enabled,v_activity_enabled,v_ad_only
 from public.daily_activity_schedule s join public.daily_activity_catalog c using(activity_key) where s.day_number=v_day;
 if v_key is null or v_key<>p_activity_key then raise exception 'Start the activity assigned for today'; end if;
 if not coalesce(v_schedule_enabled,false) or not coalesce(v_activity_enabled,false) then raise exception 'Today’s activity is disabled by the administrator'; end if;
 if coalesce(v_ad_only,false) then raise exception 'Sponsored activity requires verified ad playback'; end if;
 if exists(select 1 from public.user_daily_activity_completions where user_id=v_uid and cycle_start_date=v_start and day_number=v_day) then raise exception 'Today’s activity is already completed'; end if;
 if p_activity_key='guess_sponsor' then
  select array_agg(x.sponsor_name order by x.position) into v_options
  from (
   select q.sponsor_name,row_number() over(order by random()) as position
   from (
    select distinct sc.sponsor_name from public.sponsor_campaigns sc
    where sc.status='active' and sc.starts_at<=now() and (sc.ends_at is null or sc.ends_at>now())
     and nullif(trim(sc.sponsor_name),'') is not null
   ) q
  ) x
  where x.position<=3;
  if coalesce(array_length(v_options,1),0)<3 then
   raise exception 'The sponsor challenge is paused until three live sponsor campaigns are available. Please try another assigned activity.';
  end if;
  v_target:=v_options[1];
 end if;
 insert into public.user_daily_activity_attempts(user_id,cycle_start_date,day_number,activity_key,challenge_target,challenge_options)
 values(v_uid,v_start,v_day,v_key,v_target,coalesce(to_jsonb(v_options),'[]'::jsonb))
 on conflict(user_id,cycle_start_date,day_number) do nothing;
 select * into v_attempt from public.user_daily_activity_attempts where user_id=v_uid and cycle_start_date=v_start and day_number=v_day for update;
 if v_attempt.completed_at is not null then raise exception 'Today’s activity is already completed'; end if;
 if now()-v_attempt.started_at>interval '30 minutes' and v_key<>'coin_drop' then
  update public.user_daily_activity_attempts set started_at=now(),action_count=0,challenge_target=v_target,
   challenge_options=coalesce(to_jsonb(v_options),'[]'::jsonb) where id=v_attempt.id returning * into v_attempt;
 elsif v_key='guess_sponsor' and v_attempt.challenge_target is null then
  update public.user_daily_activity_attempts set challenge_target=v_target,challenge_options=to_jsonb(v_options)
   where id=v_attempt.id returning * into v_attempt;
 end if;
 return jsonb_build_object('attempt_id',v_attempt.id,'started_at',v_attempt.started_at,'activity_key',v_attempt.activity_key,
  'day_number',v_day,'challenge_options',coalesce(v_attempt.challenge_options,'[]'::jsonb));
end
$function$;

revoke all on function public.start_daily_activity(text) from public,anon;
grant execute on function public.start_daily_activity(text) to authenticated;
