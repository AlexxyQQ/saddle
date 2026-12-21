# 0002. Isolate session state and protect stored records

A session generation tags requests and token refreshes. Ending or replacing a
session invalidates outstanding work so an old refresh cannot restore the
signed-out session or attach its token to the next user. Share concurrent
sign-outs within a generation. Run bounded logout hooks before deleting tokens
so a hook can still unregister a push token, then remove session-scoped
preferences before publishing the signed-out state.

Keep auth tokens and encryption keys in platform secure storage. Store sensitive
records in Hive as authenticated ciphertext, with the record identifier bound
as associated data. Identifiers remain visible for enumeration and must be
opaque. A missing or incompatible key can require rebuilding an unreadable box.
An ordinary authentication failure on one record remains a storage failure.

Serialize read-modify-write operations for preferences collections and encrypted
storage. Hold the collection lock for operations that assume a consistent
snapshot. Corrupt preference values and storage failures are handled at the
adapter boundary.
