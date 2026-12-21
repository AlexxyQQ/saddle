# 0004. Preserve navigation, pagination, and permission lifecycles

Construct the router config once per app instance. Each navigator needs its
own observer instance. Restore the session before mounting the app and give a
cold-start route a way to detect whether another navigation superseded it.
Initialize localization from persisted preferences and let the locale cubit
own subsequent changes.

Keep refresh and pagination on the same loaded query. A failed refresh or
next page keeps visible results. Changing the query discards the previous
query's items and cursor. Use generation checks to discard stale loads,
serialize mutations with load commits, and keep a refresh indicator active
until its request completes.

A skipped permission is a product choice and does not grant OS access.
Recheck the OS after settings or a permission prompt. Return a typed route
result and re-evaluate the guard because skip only counts when the caller
allows it. A usable permission alternative wins over an unusable one. For
an alternative that needs several permissions, use its most restrictive status.
