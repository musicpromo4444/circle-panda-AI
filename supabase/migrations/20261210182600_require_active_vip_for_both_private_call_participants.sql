-- Require both participants to retain active VIP access throughout private-call signaling.
-- Ending/declining a call remains available so expired sessions can be cleaned up.
create or replace function public.add_vip_call_candidate(p_call_id uuid, p_candidate jsonb)
returns uuid language plpgsql security definer set search_path to ''
as $$
declare v_id uuid;
begin
 if auth.uid() is null or not exists(
   select 1 from public.vip_private_calls c
   where c.id=p_call_id and (c.caller_id=auth.uid() or c.recipient_id=auth.uid())
     and c.status in ('ringing','active')
     and exists(select 1 from public.profiles p where p.id=c.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
     and exists(select 1 from public.profiles p where p.id=c.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 ) then raise exception 'Active VIP membership for both callers is required'; end if;
 insert into public.vip_private_call_candidates(call_id,sender_id,candidate)
 values(p_call_id,auth.uid(),p_candidate) returning id into v_id;
 return v_id;
end;
$$;

create or replace function public.get_vip_call(p_call_id uuid)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare v_call public.vip_private_calls%rowtype;
begin
 select * into v_call from public.vip_private_calls
 where id=p_call_id and (caller_id=auth.uid() or recipient_id=auth.uid());
 if not found then raise exception 'Call not found or access denied'; end if;
 if not exists(select 1 from public.profiles p where p.id=v_call.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 or not exists(select 1 from public.profiles p where p.id=v_call.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now())) then
  raise exception 'Active VIP membership for both callers is required';
 end if;
 return jsonb_build_object('id',v_call.id,'thread_id',v_call.thread_id,'caller_id',v_call.caller_id,'recipient_id',v_call.recipient_id,'call_type',v_call.call_type,'status',v_call.status,'offer',v_call.offer,'answer',v_call.answer);
end;
$$;

create or replace function public.get_vip_call_candidates(p_call_id uuid)
returns table(sender_id uuid, candidate jsonb)
language plpgsql stable security definer set search_path to ''
as $$
begin
 if not exists(
   select 1 from public.vip_private_calls c
   where c.id=p_call_id and (c.caller_id=auth.uid() or c.recipient_id=auth.uid())
     and exists(select 1 from public.profiles p where p.id=c.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
     and exists(select 1 from public.profiles p where p.id=c.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 ) then raise exception 'Active VIP membership for both callers is required'; end if;
 return query select cc.sender_id,cc.candidate
 from public.vip_private_call_candidates cc
 where cc.call_id=p_call_id order by cc.created_at asc;
end;
$$;

create or replace function public.set_vip_call_offer(p_call_id uuid, p_offer jsonb)
returns boolean language plpgsql security definer set search_path to ''
as $$
begin
 if auth.uid() is null or not exists(
   select 1 from public.vip_private_calls c
   where c.id=p_call_id and c.caller_id=auth.uid() and c.status in ('ringing','active')
     and exists(select 1 from public.profiles p where p.id=c.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
     and exists(select 1 from public.profiles p where p.id=c.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 ) then raise exception 'Active VIP membership for both callers is required'; end if;
 update public.vip_private_calls set offer=p_offer,status='active',accepted_at=coalesce(accepted_at,pg_catalog.now()) where id=p_call_id;
 return true;
end;
$$;

create or replace function public.set_vip_call_answer(p_call_id uuid, p_answer jsonb)
returns boolean language plpgsql security definer set search_path to ''
as $$
begin
 if auth.uid() is null or not exists(
   select 1 from public.vip_private_calls c
   where c.id=p_call_id and c.recipient_id=auth.uid() and c.status in ('ringing','active')
     and exists(select 1 from public.profiles p where p.id=c.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
     and exists(select 1 from public.profiles p where p.id=c.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 ) then raise exception 'Active VIP membership for both callers is required'; end if;
 update public.vip_private_calls set answer=p_answer,status='active',accepted_at=coalesce(accepted_at,pg_catalog.now()) where id=p_call_id;
 return true;
end;
$$;

create or replace function public.get_my_incoming_vip_calls()
returns table(id uuid, thread_id uuid, caller_id uuid, call_type text, status text, created_at timestamptz)
language sql stable security definer set search_path to ''
as $$
 select c.id,c.thread_id,c.caller_id,c.call_type,c.status,c.created_at
 from public.vip_private_calls c
 where c.recipient_id=auth.uid() and c.status in ('ringing','active')
 and exists(select 1 from public.profiles p where p.id=c.recipient_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 and exists(select 1 from public.profiles p where p.id=c.caller_id and p.is_vip=true and (p.vip_expires_at is null or p.vip_expires_at>pg_catalog.now()))
 order by c.created_at desc limit 5;
$$;
