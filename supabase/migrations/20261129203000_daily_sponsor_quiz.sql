-- Real sponsor quiz options are drawn from active sponsor campaigns and validated server-side.
alter table public.user_daily_activity_attempts
  add column if not exists challenge_target text,
  add column if not exists challenge_options jsonb not null default '[]'::jsonb;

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
  select array_agg(x.sponsor_name) into v_options from (
   select q.sponsor_name from (
    select distinct sc.sponsor_name from public.sponsor_campaigns sc
    where sc.status='active' and sc.starts_at<=now() and (sc.ends_at is null or sc.ends_at>now())
     and nullif(trim(sc.sponsor_name),'') is not null
   ) q
   order by random() limit 3
  ) x;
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

create or replace function public.record_daily_activity_action(p_activity_key text,p_action text)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare
 v_uid uuid:=auth.uid(); v_start date; v_day integer; v_attempt public.user_daily_activity_attempts;
 v_outcome text:='Action recorded.'; v_target text; v_correct boolean:=false;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if p_action is null or length(trim(p_action))<1 or length(p_action)>80 then raise exception 'Invalid activity action'; end if;
 select cycle_start_date into v_start from public.user_daily_activity_state where user_id=v_uid for update;
 if v_start is null then raise exception 'Open Daily Activities first'; end if;
 v_day:=((now() at time zone 'utc')::date-v_start)+1;
 if v_day<1 or v_day>7 then raise exception 'Your activity cycle needs refreshing'; end if;
 select * into v_attempt from public.user_daily_activity_attempts where user_id=v_uid and cycle_start_date=v_start and day_number=v_day for update;
 if v_attempt.id is null or v_attempt.activity_key<>p_activity_key then raise exception 'Start the assigned activity first'; end if;
 if v_attempt.completed_at is not null then raise exception 'This activity is already completed'; end if;
 if now()-v_attempt.started_at>interval '30 minutes' then raise exception 'This activity attempt expired'; end if;
 if v_attempt.action_count>=20 then raise exception 'Activity action limit reached'; end if;
 if p_action='start_round' then
  case p_activity_key
   when 'wheel_spin' then v_target:=(array['Golden Panda','Bamboo Boost','Lucky Lantern','Silver Paw'])[1+floor(random()*4)::int]; v_outcome:='The wheel landed on '||v_target||'.';
   when 'secret_reveal' then v_outcome:=(array['Your prompt: leave a kind comment on a confession.','Your prompt: send someone an encouraging message.','Your prompt: share a positive thought.','Your prompt: celebrate someone in your circle.'])[1+floor(random()*4)::int];
   when 'guess_sponsor' then v_outcome:='Choose the sponsor featured in today’s campaign.';
   else v_outcome:='Your round is ready. Make your move.';
  end case;
 elsif p_activity_key='panda_cup_shuffle' then
  v_target:=(array['Left cup','Middle cup','Right cup'])[1+floor(random()*3)::int]; v_correct:=p_action=v_target;
  v_outcome:=case when v_correct then 'You found the panda token under the '||v_target||'!' else 'The panda token was under the '||v_target||'. Try again tomorrow.' end;
 elsif p_activity_key='lucky_cards' then
  v_target:=(array['Golden Panda','Bamboo Boost','Lucky Lantern'])[1+floor(random()*3)::int]; v_outcome:='Your card revealed: '||v_target||'.';
 elsif p_activity_key='mystery_box' then
  v_target:=(array['Golden Gift','Panda Badge','Lucky Bamboo','Mystery Icon'])[1+floor(random()*4)::int]; v_outcome:='Your mystery box revealed: '||v_target||'.';
 elsif p_activity_key='panda_target' then
  v_target:=(array['Target left','Bullseye','Target right'])[1+floor(random()*3)::int]; v_correct:=p_action=v_target;
  v_outcome:=case when v_correct then 'Bullseye! You hit the target.' else 'The target was '||v_target||'.' end;
 elsif p_activity_key='panda_puzzle' then
  v_target:=(array['Panda face','Golden coin','Green bamboo'])[1+floor(random()*3)::int]; v_correct:=p_action=v_target;
  v_outcome:=case when v_correct then 'Puzzle solved! You found the right piece.' else 'The matching piece was '||v_target||'.' end;
 elsif p_activity_key='guess_sponsor' then
  v_target:=v_attempt.challenge_target;
  if v_target is null then raise exception 'The sponsor challenge is unavailable. Please restart the activity.'; end if;
  v_correct:=lower(trim(p_action))=lower(trim(v_target));
  v_outcome:=case when v_correct then 'Correct! You identified the featured sponsor.' else 'Not quite. The featured sponsor was '||v_target||'.' end;
 end if;
 update public.user_daily_activity_attempts set action_count=action_count+1 where id=v_attempt.id returning * into v_attempt;
 return jsonb_build_object('action_count',v_attempt.action_count,'activity_key',v_attempt.activity_key,'outcome',v_outcome,'correct',v_correct);
end
$function$;
