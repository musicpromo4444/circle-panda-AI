# VIP call detail lifecycle guard

## Finding
The live `public.get_vip_call(uuid)` RPC checked participant identity and both users' active VIP membership, but did not constrain call status. Ended, missed, or declined calls could therefore still return their stored SDP offer/answer to a former participant.

## Change
The migration adds the same lifecycle boundary already used by candidate retrieval: only `ringing` and `active` calls can return call details. It preserves participant authorization, both VIP checks, SECURITY DEFINER, empty search_path, and authenticated-only execution.

## Safety and rollout
- Migration is committed for review; it has not been applied to the live database.
- No call rows, SDP payloads, memberships, or production grants were changed.
- Verify caller and recipient retrieval during ringing and active states, then verify ended/missed/declined states return no details before rollout.
- This change is limited to the Circle Panda rebuild and designated Supabase project.
