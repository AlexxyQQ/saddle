# 0003. Bound network credentials and user-facing failures

The API client serves first-party endpoints. Host matching controls where an
authorization header can be sent. The refresh path checks the request's session
generation and shares in-flight refresh work. The developer HTTP adapter is
debug-only and bounds self-signed certificate trust to the configured API host.

Repositories convert data exceptions to typed failures through the guard. A
failure carries a localization key and may carry backend text cleared for
display. Preserve server text on supported client errors and translate local
keys. Log and redact internal exceptions rather than forwarding raw messages,
URLs, tokens, or stacks to UI. Treat missing and malformed model fields as
decoding failures. Preserve explicit defaults and field names used by older
cache records.
