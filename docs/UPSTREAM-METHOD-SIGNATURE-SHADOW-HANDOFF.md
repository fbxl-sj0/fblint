# Derived virtual interface review

Private READY, 2026-11-06. Owner:
`01a11122-c112-7b00-9ebe-3a57f9e92562`. The dedicated integration task owns
shared composition, inventory disposition, acceptance and installation.

## Policy boundary

Proposed explicit analyzer rule `FBL-API-051` covers the native FreeBASIC gap
recorded against Pylint W0221, `arguments-differ`. A source instance method can
introduce a different overload alongside an accessible inherited virtual member
without overriding it. The compiler's actual ancestry, procedure kind and
resolved override identity identify that relationship. A parser-accepted
`Overload` modifier exempts an intentional overload declaration.

This asks the developer to review override or overload intent. It does not claim
that FreeBASIC replaces the base implementation as Python does, or that an
accepted overload necessarily causes a runtime error. It supplies no automatic
rewrite. Ordinary overrides, static members, unrelated owners, nonvirtual base
members, private base members and explicitly written overloads stay quiet.

`FBL-API-014` retains ownership of changes to inherited optional/default
arguments. `FBL-METH-003` retains same-shape nonvirtual hiding. API-051 does not
duplicate those findings. Renaming a formal alone does not change the native
call interface. Invalid override parameter modes remain compiler errors.

## Required compiler observation

Final method attributes cannot distinguish deliberate overloads: modern FB adds
the overload flag implicitly. Two private compiler postimages retain the actual
accepted header choice without changing attributes, AST layout or generated code:

```
CAP <module> written-procedure-overload-inputs available|unavailable
K symbol <procedure-id> procedure-header-written-overload:<statement-id> 0|1
```

Every accepted prototype and definition gets an independent observation,
including explicit absence. A later definition cannot overwrite its prototype's
choice. The existing generic symbol-property reader accepts this envelope;
no schema version or common reader patch is required.

The consumer validates header ownership, complete observation coverage, native
capabilities, finalized ancestry and source freshness before publishing API-051 findings.
Malformed, missing, duplicate or contradictory inputs refuse analysis atomically.
Native locations and macro origins supply physical diagnostic sites. Source
bytes validate those sites; they do not reconstruct signatures or bindings.

## Adoption

Work root: `C:/fblint/build/method-signature-shadow-work`.
`METHOD-SHADOW-ADOPTION01.json` records exact before hashes and postimages.
`method-signature-shadow-consumer.patch` contains the rule, explicit selection,
native fact request and generated engine/input registries.
`method-signature-shadow-compiler.patch` contains only parser/procedure and
semantic-model observation changes. Use both parts together and rebase by the
before hashes if shared inputs have changed. Preserve all peer work.

The private consumer uses `-O 0`, `-exx`, `-mt` and compiler warnings. Its full
include closure is recorded. This is functional private qualification, not
release optimization, combined ruleset acceptance or installed promotion.
The initial `-O 1` attempt exceeded its 300-second limit; its identified compiler
children were stopped. Automatic approval review blocked deletion of that
attempt's two temporary C/assembly files, about 100 MB total.

## Evidence

Use `METHOD-SHADOW-READY01.json` as the completion gate. It pins
the exact tools, adoption patches, source closure and applicable receipts.
Earlier receipts with another consumer hash are historical observations.
The official upstream inventory remains unchanged and receives zero credit
from this private worker.

- Fourteen declaration cases include thirteen accepted sources, four exact
  API-051 findings, and one compiler-rejected parameter-mode control.
- Thirteen scope checks cover text/binary models, Win64/Win32/Linux64 frontend
  models, namespaces, case folding, continued headers, static methods, includes,
  macro headers, suppression and separate prototype/definition overload choices.
- Seventeen controls cover eleven missing, unavailable or malformed-evidence
  refusals, report-only fixes, ignored selection, jobs, source-only mode,
  automatic fact requests and stale source bytes.
- Five ownership checks preserve API-014 and METH-003 output against the prior
  private consumer, and verify combined selection without duplicate defaults.
- The 820-include native build has zero input drift or compiler diagnostics.
  Eleven production BASIC files lint clean. Three discovery checks and two
  scratch patch applications pass for all thirteen adoption files.

Compiler qualification includes 14 separate written-header observations and
eight code generations with byte-identical C between baseline and modified
compilers, with semantic output enabled and disabled. Separate accepted/rejected
call probes confirm the existing optional-argument boundary through both
compilers. That behavior belongs to API-014, not this new rule.

## Upstream reference

The private reference is Pylint v3.3.8,
`pylint/checkers/classes/class_checker.py`, pinned in the READY manifest.
Its `_different_parameters` and `_check_signature` implementation distinguishes
arity review from optional/default signature changes. Python keyword-only,
variadic and runtime replacement behavior is not imported into FreeBASIC.

[Pylint W0221 documentation](https://pylint.pycqa.org/en/latest/user_guide/messages/warning/arguments-differ.html)
and [reference source](https://github.com/pylint-dev/pylint/blob/v3.3.8/pylint/checkers/classes/class_checker.py).

<!-- end of UPSTREAM-METHOD-SIGNATURE-SHADOW-HANDOFF.md -->
