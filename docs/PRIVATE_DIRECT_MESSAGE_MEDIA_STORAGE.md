# Private direct-message media storage

## Scope
Creates a dedicated private `direct-message-media` bucket for direct and dating conversation attachments. It does not alter the existing `group-media` or dating-profile buckets.

## Object key contract
`<sender-user-uuid>/<conversation-uuid>/<random-object-name>.<extension>`

The upload policy requires the first folder to equal the authenticated user and the second folder to identify a conversation in which that user is a member. The conversation must be `direct` or `dating`.

## Read authorization
An authenticated participant can read an object only when a persisted message references that exact object path, the message belongs to the matching direct/dating conversation, and the participant is still a conversation member. The general read policy deliberately excludes `view_once = true`; one-time attachments require a separate claim/expiry flow and must not be exposed through ordinary signed URLs.

## Rollout constraints
- This migration is committed for review only and has not been applied to Supabase.
- Frontend upload/retrieval integration is a separate follow-up. Use this bucket and exact object-key contract.
- Do not make the bucket public.
- Do not use `getPublicUrl`. Fetch attachments through authenticated Storage requests or short-lived signed URLs created only after the caller's membership check.
- The existing `send_dm_message` RPC accepts `p_media_path` and `p_media_type`. Its sender-ownership hardening is tracked separately in PR #22.
- Test sender upload, recipient read, unrelated-user denial, non-member denial after membership removal, and view-once denial with two authenticated accounts before rollout.
