create or replace function public.send_panda_secret_authenticated(p_username text,p_body text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_recipient uuid; v_secret uuid; v_sender uuid := (select auth.uid());
begin
 if v_sender is null then raise exception 'Sign in to send from your profile'; end if;
 if length(trim(coalesce(p_body,''))) < 1 or length(p_body) > 1000 then raise exception 'Message must be between 1 and 1000 characters'; end if;
 select id into v_recipient from public.profiles where lower(username)=lower(trim(p_username)) limit 1;
 if v_recipient is null then raise exception 'Username not found'; end if;
 if v_recipient=v_sender then raise exception 'You cannot send a secret to yourself'; end if;
 insert into public.panda_secrets(recipient_id,sender_id,body,secret_type)
 values(v_recipient,null,trim(p_body),'received') returning id into v_secret;
 insert into public.panda_secret_senders(secret_id,sender_id) values(v_secret,v_sender);
 return v_secret;
end
$$;
revoke all on function public.send_panda_secret_authenticated(text,text) from public,anon;
grant execute on function public.send_panda_secret_authenticated(text,text) to authenticated;
drop policy if exists panda_secrets_authenticated_insert on public.panda_secrets;
