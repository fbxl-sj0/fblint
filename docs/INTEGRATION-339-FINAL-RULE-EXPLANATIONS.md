# Ruleset 2026.12.339: final rule explanations

Ruleset `.339` replaces the last seven generic family placeholders with
source-specific summaries and useful rule-browser families.

- `FBL301` (`shared-state ownership`) covers mutable source `Shared` storage
  whose file header lacks recognized ownership-boundary documentation.
- `FBL316` (`pointer safety`) covers a compiler-selected result slot that
  receives the address of callee-local storage that expires before caller use.
- `FBL320` (`bindings and ABI`) covers target-sized `Integer`/`UInteger` or
  opaque pointer storage in an external `LIBRARY` prototype.
- `FBL601` and `FBL613` (`error handling`) describe the structured
  `ON ERROR RESUME NEXT` compiler diagnostic and stale `ERR` reads on accepted
  control-flow paths.
- `FBL602` (`loop correctness`) describes selected `Sleep` calls inside loops
  without a recognized deadline or cooperative interval.
- `FBL603` (`Boolean logic`) is the legacy fallback for eager pointer or array
  guard expressions when the more specific `FBL-BOOL` rules are disabled.
- `FBL610` retains its specific dead-operation summary and is grouped under
  `control flow` in the runtime and generated rule index.

These explanations retain the implementation limits: file-header ownership
conventions are documentation checks, pointer findings require compiler-owned
address facts, ABI findings use selected prototypes, and flow findings require
accepted compiler control flow. Rule eligibility, messages, IDs and upstream
dispositions are unchanged. The generated 886-row rule index now contains no
generic family-placeholder summaries.

VS Code obtains the same family and summary through `--engine all --list-rules`
and `--engine all --explain <rule>`. Stable IDs and JSONL continue to serve AI
and other machine clients without a duplicate extension-side rule registry.

Candidate build and interface evidence is recorded in the `.339` static review
checkpoint in `fblint_289_static_review.md`.
