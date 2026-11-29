-- Complete Panda Secret Profile: genuinely anonymous sender identity and public share page.
create table if not exists public.panda_secret_senders (
  secret_id uuid primary key references public.panda_secrets(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.panda_secret_senders enable row level security;
drop policy if exists panda_secret_senders_owner_read on public.panda_secret_senders;
create policy panda_secret_senders_owner_read on public.panda_secret_senders
 for select to authenticated using (sender_id = auth.uid());
revoke all on public.panda_secret_senders from anon, authenticated;
grant select on public.panda_secret_senders to authenticated;

-- Preserve the sender's Sent folder privately, but never expose sender_id to recipients.
insert into public.panda_secret_senders(secret_id,sender_id)
select id,sender_id from public.panda_secrets
where sender_id is not null
on conflict (secret_id) do nothing;
update public.panda_secrets set sender_id = null where sender_id is not null;

create or replace function public.get_my_panda_secret_sent()
returns table(id uuid, body text, created_at timestamptz)
language sql security definer set search_path = ''
as $$
 select s.id,s.body,s.created_at
 from public.panda_secrets s
 join public.panda_secret_senders p on p.secret_id=s.id
 where p.sender_id=(select auth.uid())
 order by s.created_at desc limit 100
$$;
revoke all on function public.get_my_panda_secret_sent() from public, anon;
grant execute on function public.get_my_panda_secret_sent() to authenticated;

create or replace function public.get_public_panda_secret_page(p_username text)
returns table(username text, display_name text)
language sql stable security definer set search_path = ''
as $$
 select p.username, coalesce(nullif(p.display_name,''),p.username)
 from public.profiles p
 where lower(p.username)=lower(trim(p_username))
 limit 1
$$;
revoke all on function public.get_public_panda_secret_page(text) from public;
grant execute on function public.get_public_panda_secret_page(text) to anon, authenticated;

create or replace function public.submit_public_panda_secret(p_username text,p_body text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare v_recipient uuid; v_secret uuid;
begin
 if length(trim(coalesce(p_body,''))) < 1 or length(p_body) > 1000 then
   raise exception 'Message must be between 1 and 1000 characters';
 end if;
 select id into v_recipient from public.profiles
 where lower(username)=lower(trim(p_username)) limit 1;
 if v_recipient is null then raise exception 'This secret profile could not be found'; end if;
 insert into public.panda_secrets(recipient_id,sender_id,body,secret_type)
 values(v_recipient,null,trim(p_body),'received') returning id into v_secret;
 return v_secret;
end
$$;
revoke all on function public.submit_public_panda_secret(text,text) from public;
grant execute on function public.submit_public_panda_secret(text,text) to anon, authenticated;
