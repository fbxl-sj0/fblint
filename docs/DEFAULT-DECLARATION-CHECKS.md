# Written default-argument restriction

FBL-DESIGN-012 is enabled only by explicit selection. It restricts written
parameter default initializers in the accepted translation unit. Optional
arguments are valid FreeBASIC; this warning is API policy, not proof of a bug.

```powershell
fb_linter.exe --select FBL-DESIGN-012 --require-semantic program.bas
```

This adapts
[clang-tidy's fuchsia-default-arguments-declarations check](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/default-arguments-declarations.html).
Default, strict and style profiles do not gain this restriction. No default is
removed automatically, since doing so could break callers and compatibility.
The rule does not diagnose calls that omit an argument. Declaration and call
policies are independent, even when the explicit call value equals the default.

## Original declarations, not reconstructed signatures

The compiler supplies each original parameter's initializer relationship and
formal-declaration receipts. The check does not split signatures, search for an
equals sign or infer optionality from a name. A descriptor parameter marked
`= Any` does not have an optional initializer and is not a candidate.

Original identities matter. When a prototype declares a required parameter,
FreeBASIC can accept a default written only on the body but discard it while
merging the canonical signature. The original native initializer relationship
still proves that declaration. Conversely, a body that merely inherits a
prototype's default is not another written default. A prototype and body that
each explicitly write a default produce two findings, one for each writing.
Repeated exports of the same original initializer do not duplicate its finding.

The policy includes prototype-only APIs, implementations, private methods,
included and foreign declarations, constructor parameters and nested callback
signatures. Compiler-created and runtime-only signatures have no parser-owned
written-formal receipt and do not become declarations under review.

## Locations and safety

Mapped parameter names supply physical sites. An unnamed scalar prototype
uses its compiler-recorded BYVAL/BYREF word, or AS when no mode was written.
Generated names use observed macro ancestry and the real invocation anchor.
Multiple generated formals at one anchor retain their original identities in
the message so distinct defaults are not silently deduplicated.

If an original initializer is known but the producer supplies neither a
physical name nor an invocation anchor, the warning is explicitly unlocated
at line and column zero. The root path identifies the analyzed translation
unit, not a claimed declaration file. Such findings cannot consume a line
suppression. Include-file findings use the actual header and its suppression.

Fresh file bytes and digests are verified before findings are staged. Spelling
checks follow declared source encoding, and reporting columns count UTF-16
code units. The pass owns its indexes rather than changing shared alias or
metric scratch state. Identity, source, retention or work-limit failures abort
publication with an analysis error, never a successful empty result. Explicitly
disabling semantic analysis disables the check.

<!-- end of DEFAULT-DECLARATION-CHECKS.md -->
