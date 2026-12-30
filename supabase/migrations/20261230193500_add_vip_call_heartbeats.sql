-- Keep active VIP calls from remaining stuck after a browser or device disappears.
ALTER TABLE public.vip_private_calls
  ADD COLUMN caller_heartbeat_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  ADD COLUMN recipient_heartbeat_at timestamptz NOT NULL DEFAULT pg_catalog.now();

CREATE OR REPLACE FUNCTION public.set_vip_call_answer(p_call_id uuid, p_answer jsonb)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Sign in is required'; END IF;
  IF p_answer IS NULL THEN RAISE EXCEPTION 'A call answer is required'; END IF;
  UPDATE public.vip_private_calls c
  SET answer = p_answer,
      status = 'active',
      accepted_at = COALESCE(c.accepted_at, pg_catalog.now()),
      recipient_heartbeat_at = pg_catalog.now()
  WHERE c.id = p_call_id
    AND c.recipient_id = auth.uid()
    AND c.status IN ('ringing', 'active')
    AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id=c.caller_id AND p.is_vip=true AND (p.vip_expires_at IS NULL OR p.vip_expires_at>pg_catalog.now()))
    AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id=c.recipient_id AND p.is_vip=true AND (p.vip_expires_at IS NULL OR p.vip_expires_at>pg_catalog.now()));
  IF NOT FOUND THEN RAISE EXCEPTION 'Call not found or active VIP membership for both callers is required'; END IF;
  RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.heartbeat_vip_private_call(p_call_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_call public.vip_private_calls%ROWTYPE;
  v_now timestamptz := pg_catalog.now();
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Sign in is required'; END IF;
  SELECT * INTO v_call
  FROM public.vip_private_calls c
  WHERE c.id=p_call_id AND (c.caller_id=auth.uid() OR c.recipient_id=auth.uid())
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Call not found or access denied'; END IF;
  IF v_call.status NOT IN ('ringing','active') THEN RETURN false; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id=v_call.caller_id AND p.is_vip=true AND (p.vip_expires_at IS NULL OR p.vip_expires_at>v_now))
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id=v_call.recipient_id AND p.is_vip=true AND (p.vip_expires_at IS NULL OR p.vip_expires_at>v_now)) THEN
    UPDATE public.vip_private_calls SET status='ended',ended_at=v_now WHERE id=p_call_id AND status IN ('ringing','active');
    RETURN false;
  END IF;
  IF auth.uid()=v_call.caller_id THEN
    UPDATE public.vip_private_calls SET caller_heartbeat_at=v_now WHERE id=p_call_id;
    IF v_call.status='active' AND v_call.recipient_heartbeat_at < v_now - interval '45 seconds' THEN
      UPDATE public.vip_private_calls SET status='ended',ended_at=v_now WHERE id=p_call_id AND status='active';
      RETURN false;
    END IF;
  ELSE
    UPDATE public.vip_private_calls SET recipient_heartbeat_at=v_now WHERE id=p_call_id;
    IF v_call.status='active' AND v_call.caller_heartbeat_at < v_now - interval '45 seconds' THEN
      UPDATE public.vip_private_calls SET status='ended',ended_at=v_now WHERE id=p_call_id AND status='active';
      RETURN false;
    END IF;
  END IF;
  RETURN true;
END;
$function$;

REVOKE ALL ON FUNCTION public.heartbeat_vip_private_call(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.heartbeat_vip_private_call(uuid) TO authenticated;
