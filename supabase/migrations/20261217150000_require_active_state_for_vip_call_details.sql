-- Do not disclose SDP details after a VIP call has ended.
-- Candidate reads already require ringing/active; apply the same lifecycle boundary
-- to the offer/answer read RPC so ended or missed calls cannot retrieve old SDP.
create or replace function public.get_vip_call(p_call_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_call public.vip_private_calls%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Sign in is required';
  end if;

  select * into v_call
  from public.vip_private_calls
  where id = p_call_id
    and (caller_id = auth.uid() or recipient_id = auth.uid())
    and status in ('ringing', 'active');

  if not found then
    raise exception 'Active call not found or access denied';
  end if;

  if not exists (
    select 1 from public.profiles p
    where p.id = v_call.caller_id
      and p.is_vip = true
      and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
  ) or not exists (
    select 1 from public.profiles p
    where p.id = v_call.recipient_id
      and p.is_vip = true
      and (p.vip_expires_at is null or p.vip_expires_at > pg_catalog.now())
  ) then
    raise exception 'Active VIP membership for both callers is required';
  end if;

  return jsonb_build_object(
    'id', v_call.id,
    'thread_id', v_call.thread_id,
    'caller_id', v_call.caller_id,
    'recipient_id', v_call.recipient_id,
    'call_type', v_call.call_type,
    'status', v_call.status,
    'offer', v_call.offer,
    'answer', v_call.answer
  );
end;
$function$;

revoke all on function public.get_vip_call(uuid) from public, anon;
grant execute on function public.get_vip_call(uuid) to authenticated;
