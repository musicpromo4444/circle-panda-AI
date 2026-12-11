-- Do not expose WebRTC ICE candidates after a private call has ended.
-- Call cleanup remains available through end_vip_private_call; signaling reads are active-call only.
create or replace function public.get_vip_call_candidates(p_call_id uuid)
returns table(sender_id uuid, candidate jsonb)
language plpgsql stable security definer set search_path to ''
as $$
begin
 if auth.uid() is null or not exists(
   select 1 from public.vip_private_calls c
   where c.id=p_call_id
     and (c.caller_id=auth.uid() or c.recipient_id=auth.uid())
     and c.status in ('ringing','active')
     and exists(select 1 from public.profiles p where p.id=c.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
     and exists(select 1 from public.profiles p where p.id=c.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 ) then raise exception 'Active call and VIP membership for both callers are required'; end if;

 return query
 select cc.sender_id,cc.candidate
 from public.vip_private_call_candidates cc
 where cc.call_id=p_call_id
 order by cc.created_at asc;
end;
$$;
