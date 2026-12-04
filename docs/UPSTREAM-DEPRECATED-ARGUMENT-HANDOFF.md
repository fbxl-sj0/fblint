# Deprecated native API arguments

Private READY, 2026-11-06. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`. The dedicated integration task owns
shared composition, official inventory disposition, acceptance and installation.

## Policy

Explicit analyzer rule `FBL-API-052` is the FreeBASIC analogue of Pylint W4903,
`deprecated-argument`, including its old W1511 ID. It reports a call that actually
supplies a configured deprecated formal position. It does not infer deprecation
from an identifier, API age, a Python library or the installed SDK version.

Example CLI policy:

```
--select FBL-API-052 --deprecated-arguments "Legacy.Read#2|Old mode is retired|ReadOptions"
```

The equivalent configuration is:

```toml
[fblint]
deprecated-arguments = "Legacy.Read#2|Old mode is retired|ReadOptions"
```

Entries use `qualified.BASIC.name#position|reason|replacement`, separated by
semicolons. Advice fields are optional. Positions are one-based and exclude
hidden receivers. A selector applies to the fixed formal at that position of
every matching overload. Names are case-insensitive compiler-qualified BASIC
declaration names, including the declaring type for methods; C aliases are not
alternative spellings of those selectors. Registry ownership includes deciding
which library version and overload family the deprecation policy covers.

Limits are 128 entries, 16384 configuration bytes, 1024-byte qualified names,
formal positions 1 through 1024 and 512 bytes per advice field. Duplicate
API/position selectors, empty entries, control characters and malformed fields
are rejected before analysis. Empty configuration disables the policy; an empty
CLI value keeps the existing required-option rejection. CLI settings override
configuration and `--show-settings` exposes the canonical registry.

Explicitly supplying the same value as a default still reports. An omitted
argument, including an empty optional slot before another supplied argument,
does not. Direct functions, Subs, methods, virtual interfaces, static methods,
properties, constructors, descriptor arguments and C imports use their actual
selected formals. Variadic tails have no individually declared formal position.
Unresolved indirect targets stay quiet. Replacement text is advice, with no
automatic rewrite or claim that removing the argument preserves behavior.

## Semantic contract

The compiler already exports the facts this rule needs. No new compiler patch
was necessary for API-052. Selected procedure IDs, G formal ownership/ordinals,
native ARG identities, original `call-argument-expression` receipts and default
flags distinguish written arguments from synthesized values. CDECL load order
does not determine source position; hidden virtual receivers are mapped through
the compiler's static interface.

The module's independently emitted `parsed-call-argument-count` closes the
original-input inventory. Removing both K and H input records cannot silently
make an argument appear omitted. The consumer validates this closure, required
capabilities, formal ownership and source freshness before publishing API-052
findings. Actual macro origins and physical locations supply call sites.

## Parent and adoption

Work root: `C:/fblint/build/deprecated-argument-work`.
The parent is the sealed API-051 packet in
`build/method-signature-shadow-work/METHOD-SHADOW-READY01.json`.
Its sources remain unchanged. One unrelated canonical input,
`fb_linter_semantic_native_comparisons.bi`, changed after that parent was sealed;
its current hash was recorded before building this combined consumer. The build
then observed zero input drift across its 822 actual includes.

`DEPRECATED-ARGUMENT-ADOPTION01.json` contains exact preimages and postimages.
`deprecated-argument-delta.patch` has eleven changes relative to the parent.
`deprecated-argument-combined.patch` has thirteen changes relative to current
canonical linter inputs and includes both API-051 and API-052. Both patches were
checked and applied to bounded scratch copies, with resulting text compared to
the postimages. The parent compiler observation patch is referenced separately
because combined API-051 still needs its written-Overload fact.

Use `DEPRECATED-ARGUMENT-READY01.json` as the immutable completion gate. The
private consumer was built with `-O 0`, `-exx`, `-mt` and all compiler warnings.
Release optimization, shared composition, combined acceptance and installed
promotion remain integration-owned. Official W4903/W1511 dispositions remain
unchanged and this worker awards zero inventory credit.

## Focused qualification

- The initial matrix reports all thirteen marked findings. Five configurations
  reproduce 65 exact findings using Win64, Win32 and Linux64 frontend models,
  text/binary sidecars and UTF-16 source.
- Eleven scope checks cover macros, namespace imports, physical remapping,
  suppression, Unicode columns, included callers, continued calls, unmatched
  policies, C-alias exclusions, required slots and variadic tails.
- Twenty-four controls include seventeen atomic malformed/missing-evidence
  refusals, report-only fixes, ignored selection, jobs, source-only mode,
  automatic facts, stale source bytes and empty configuration.
- Twenty-four configuration checks cover grammar, bounds, canonical settings,
  precedence and explanation. Five cache checks prove cold/warm hits 0/1,
  changed-policy hits 0/1 and reuse of the original policy at 1.
- Functional TOML policy and two-root jobs 1/4 runs pass. The parent API-051
  findings match exactly. Ten production BASIC files lint clean; fourteen
  fixtures retain one reviewed FBL004 advisory for intentional Unicode text.

Win32/Linux64 entries are frontend model analysis, not application execution on
those operating systems. No shared or installed acceptance is claimed.

## Upstream reference

The packet pins Pylint v3.3.8 `pylint/checkers/deprecated.py`. Its deprecated
argument registry uses inferred qualified APIs and positional/keyword argument
presence. FreeBASIC uses native fixed-formal positions and makes no Python
keyword-argument assumption.

[Pylint W4903 documentation](https://pylint.readthedocs.io/en/v3.0.4/user_guide/messages/warning/deprecated-argument.html)
and [reference implementation](https://github.com/pylint-dev/pylint/blob/v3.3.8/pylint/checkers/deprecated.py).

<!-- end of UPSTREAM-DEPRECATED-ARGUMENT-HANDOFF.md -->
