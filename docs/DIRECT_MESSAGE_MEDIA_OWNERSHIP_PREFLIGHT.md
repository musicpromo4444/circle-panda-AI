# Direct-message media ownership preflight

## Finding

A read-only inspection of the designated project on 2026-12-12 found that
`public.send_dm_message(uuid,text,text,text,text)` verifies authentication,
conversation membership, block state, message length/type, and idempotency.
Its current body inserts `p_media_path` into `public.messages` without
binding that path to the authenticated sender or the direct conversation.

The existing storage policy inventory returned no policy explicitly scoped to
direct-message media. The visible group-media policy is group-specific and
must not be repurposed for direct messages.

## Why this matters

A valid conversation participant may be able to submit a path they do not own
or a path from another context. Whether that path is readable depends on the
bucket and its policies; the RPC currently does not establish ownership itself.
This is a verified missing server-side validation, not proof that another
user's private file is currently readable.

## Safe next implementation

Before changing the live function, establish the actual direct-message bucket,
upload path convention, and its SELECT/INSERT/UPDATE/DELETE policies. Then
update the RPC to require the sender-owned path prefix and confirm that the
path belongs to the correct direct-message storage context. Add two-account
tests for own path, other user's path, unrelated bucket path, and text-only
messages.

Do not apply a speculative path-prefix migration: the live bucket inventory
did not establish a dedicated direct-message bucket or path convention.

## Read-only verification

Run `docs/direct-message-media-ownership-preflight.sql` against
`chcyncvieekjousgzlrg`. The script contains catalog, privilege, and policy
SELECTs only. It does not read message contents or storage object names, and
does not modify schema, policies, files, or user data.

## Scope

This is a repository-only security preflight. It does not change application
behaviour or production permissions. It is separate from the pending secure
message-write rollout and the VIP call-candidate change.
