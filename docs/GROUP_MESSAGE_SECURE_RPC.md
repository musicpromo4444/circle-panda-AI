# Secure group-message send contract

The Groups feature now submits messages through `public.send_group_message` rather than inserting directly into `public.messages`.

## Client request

The UI passes the authenticated group identifier, body, optional media metadata/path, reply target, view-once flag, and a per-draft idempotency key. The RPC resolves the group's conversation on the server; the browser does not choose the conversation or sender identity.

## Server enforcement verified in the designated Supabase project

Read-only inspection of `chcyncvieekjousgzlrg` confirmed the RPC signature:

`send_group_message(p_group_id uuid, p_body text, p_media_type text, p_media_path text, p_reply_to_id uuid, p_view_once boolean, p_idempotency_key text)`

The function is SECURITY DEFINER with an empty search path. It derives the sender from `auth.uid()`, checks group membership, group activation/member threshold, send-message settings, reply target conversation, media type/path ownership, and idempotency scoped to the sender and group conversation.

## Retry behaviour

The client keeps the idempotency key and uploaded object path while the exact draft remains unchanged after an ambiguous send failure. Editing the body, attachment identity, reply target, view-once choice, or group creates a new key. A successful RPC clears the pending key. If an upload itself fails, its path is cleared so the next attempt can upload again.

An ambiguous failed request can leave an uploaded object if the server did not accept the message. This is preferable to deleting an object that may already be referenced by a message after a lost response; a future storage-orphan cleanup job should use a conservative age threshold and verify no message references the object before removal.

## Rollout constraint

This frontend change is committed separately from production. Before revoking direct authenticated message-table writes, deploy the matching frontend and verify group text/media/reply/view-once sends with two real accounts. The existing direct-message flow and its separate secure RPC are unchanged.
