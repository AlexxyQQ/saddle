# 0005. Bound telemetry and notification side effects

Serialize analytics identity and queue updates so each event is associated
with the identity active when tracked. Switch analytics sessions when identity
changes. Use opaque identifiers and an allowlist of event fields. Persist the
bounded queue before delivery, acknowledge per destination and deduplicate by
event ID because a crash can cause a batch to be resent. Release the lock
during delivery so slow destinations cannot delay sign-out. Isolate logging
sink and analytics failures from app error handling and redact before sending
events to a sink.

A native notification callback is a static entry point and may run in another
isolate. Bridge action delivery to the router instance that owns the
subscription. A live tap supersedes a pending cold-start destination. Delay a
cold-start navigation until the router is mounted. Route only recognized
destination identifiers and avoid logging untrusted payload values. Background
handling uses its own initialization and does not depend on the UI container
having started.
