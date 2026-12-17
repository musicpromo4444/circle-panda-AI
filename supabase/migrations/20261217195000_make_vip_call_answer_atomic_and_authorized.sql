-- Make answering a VIP call one atomic, fully-authorized state transition.
-- The recipient check, live-state check, and both VIP expiry checks are part
-- of the UPDATE predicate to avoid a validation/update race.
create or replace function public.set_vip_call_answer(p_call_id uuid, p_answer jsonb)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if auth.uid() is null then
    raise exception 'Sign in is required';
  end if;
  if p_answer is null then
    raise exception 'A call answer is required';
  end if;

  update public.vip_private_calls c
  set answer = p_answer,
      status = 'active',
      accepted_at = coalesce(c.accepted_at, pg_catalog.now())
  where c.id = p_call_id
    and c.recipient_id = auth.uid()
    and c.status in ('ringing', 'active')
    and exists (
      select 1 from public.profiles p
      where p.id = c.caller_id
        and p.is_vip = true
        and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
    )
    and exists (
      select 1 from public.profiles p
      where p.id = c.recipient_id
        and p.is_vip = true
        and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
    );

  if not found then
    raise exception 'Call not found or active VIP membership for both callers is required';
  end if;
  return true;
end;
$function$;

revoke all on function public.set_vip_call_answer(uuid,jsonb) from public, anon;
grant execute on function public.set_vip_call_answer(uuid,jsonb) to authenticated;
