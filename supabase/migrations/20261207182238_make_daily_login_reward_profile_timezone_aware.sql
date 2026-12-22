-- Award the daily login XP once per calendar day in the member's saved timezone.
-- Invalid or missing timezone values safely fall back to UTC.
create or replace function public.award_daily_login_xp()
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_uid uuid := auth.uid();
  v_ref uuid;
  v_timezone text;
  v_today date;
begin
  if v_uid is null then
    raise exception 'Sign in is required';
  end if;

  select p.timezone
    into v_timezone
    from public.profiles p
   where p.id = v_uid;

  if v_timezone is null or not exists (
    select 1 from pg_catalog.pg_timezone_names z where z.name = v_timezone
  ) then
    v_timezone := 'UTC';
  end if;

  v_today := (pg_catalog.now() at time zone v_timezone)::date;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(v_uid::text));

  if exists (
    select 1
      from public.user_activity_events e
     where e.user_id = v_uid
       and e.activity_key = 'daily_login'
       and (e.created_at at time zone v_timezone)::date = v_today
  ) then
    return pg_catalog.jsonb_build_object('awarded', false, 'reason', 'already_claimed_today');
  end if;

  v_ref := gen_random_uuid();
  insert into public.user_activity_events(user_id, activity_key, reference_id)
  values (v_uid, 'daily_login', v_ref);

  perform public.award_xp_for_activity(v_uid, 'daily_login', v_ref);
  return pg_catalog.jsonb_build_object('awarded', true);
end;
$function$;

revoke all on function public.award_daily_login_xp() from public, anon;
grant execute on function public.award_daily_login_xp() to authenticated;
