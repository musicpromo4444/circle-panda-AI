-- Keep a call unanswered until the recipient submits an answer.
-- Previously setting the caller's SDP offer changed status to active, bypassing
-- the unanswered-call timeout even when the recipient never accepted.
create or replace function public.set_vip_call_offer(p_call_id uuid, p_offer jsonb)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if auth.uid() is null then
    raise exception 'Sign in is required';
  end if;
  if p_offer is null then
    raise exception 'A call offer is required';
  end if;

  update public.vip_private_calls c
  set offer = p_offer
  where c.id = p_call_id
    and c.caller_id = auth.uid()
    and c.status in ('ringing','active')
    and exists (
      select 1 from public.profiles p
      where p.id = c.caller_id and p.is_vip = true
        and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
    )
    and exists (
      select 1 from public.profiles p
      where p.id = c.recipient_id and p.is_vip = true
        and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
    );

  if not found then
    raise exception 'Call not found or active VIP membership for both callers is required';
  end if;
  return true;
end;
$function$;

revoke all on function public.set_vip_call_offer(uuid,jsonb) from public, anon;
grant execute on function public.set_vip_call_offer(uuid,jsonb) to authenticated;
