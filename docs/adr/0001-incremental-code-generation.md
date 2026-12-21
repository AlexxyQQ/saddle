# 0001. Run code generation incrementally

Run the incremental builder against its cached asset graph when inputs change.
A generated registry can depend on declarations across multiple features, so
a restriction based solely on output filenames could leave that registry
stale. The changed-files command records a checkpoint only after a successful
build of stable inputs.
