<!-- Project: fb-linter upstream-rule audit
File: UPSTREAM-DECIMAL-FLOAT-HANDOFF.md
Purpose: Hand over the private decimal floating-literal consumer and producer.
Responsibilities: Exact policy, compiler contract and focused qualification.
This file intentionally does NOT claim shared acceptance or installation.
-->

# Decimal construction from floating literals, 2026-10-29

Explicit-only `FBL-NUM-061`, category `num`, adapts Ruff
[`decimal-from-float-literal` / RUF032](https://docs.astral.sh/ruff/rules/decimal-from-float-literal/).
The implementation and fixtures are retained at revision
`dc988f67760053f7e7e2456dff2aed146b6accb9` under
`C:\fblint\build\decimal-float-literal-work\upstream` with their license and
hashes in `UPSTREAM-RUFF.json`. No differential Ruff executable test is claimed.

The predicate requires a first positional floating literal, allowing grouping
and unary signs. Exactly representable literals such as `0.5` also qualify.
Named constants, explicit conversions, calculations, other argument positions
and omitted defaults are distinct inputs. The warning requests review because
changing binary floating input to decimal text can change the numeric value.
There is no automatic rewrite.

FreeBASIC has no one standard decimal class. `--decimal-string-types` and the
matching configuration key explicitly identify canonical qualified types whose
string constructors consume exact decimal text. The policy is empty by default.
A Decimal-like name never establishes a contract. Typedef construction resolves
to the compiler-selected underlying owner. The consumer additionally requires
an accessible, compiler-selected constructor with a direct string parameter;
the remaining original arguments and their passing modes participate in lookup.
A string probe which still selects a numeric constructor creates no advice.

## Compiler facts

`CONSTRUCTOR-STRING-PRODUCER01.json` records the private three-object overlay
above the sealed collection producer. Its baseline relink matches that producer
after normalization of the PE timestamp/checksum. No RTL is rebuilt. The patch
is `compiler/constructor-string.patch`; it follows the collection producer's
headers and source preimages, not an arbitrary current compiler snapshot.
Preserve intervening shared compiler changes when composing it.

The central successful constructor overload lookup observes the original
floating CONST input. A second lookup substitutes stack descriptors with the
same ordinary narrow-string-literal shape and retains the argument tail and
modes. Access is checked in the actual parser context. The guarded semantic
probe neither allocates AST nodes/literals nor registers replacement calls.
The original selection remains unchanged. Frontend-local observation state
resets with the expression exporter and is never shared between processes.

Full metadata advertises `constructor-string-inputs`. Each observation has a
`K expression` property named `constructor-string-query:<ordinal>` containing
ten escaped tab-separated fields:

| Field | Meaning |
| --- | --- |
| 0 | Contract version, currently 1 |
| 1 | Original selected constructor identity |
| 2 | Owning UDT identity |
| 3 | Originally supplied argument count, excluding THIS |
| 4 | Original first-argument mode, including default mode -1 |
| 5 | Alternative selected constructor identity, or zero |
| 6 | selected, inaccessible, ambiguous or no-match |
| 7 | Lookup error number |
| 8 | Parser procedure identity, or zero |
| 9 | Original full floating datatype |

Exact `H` edges name the original and any selected alternative. The global
namespace carries `constructor-string-query-count:<module>`. The native
consumer checks counts, ordinals, typed identities and edge closure before
joining an observation to an actual CALL's original first argument. Speculative
conversion queries alone cannot create findings. Queries and edges are indexed
under explicit work/depth limits; query storage uses the observed count.

Single numeric-only constructors can bypass overload lookup. Their types have
no direct string constructor signature and are ineligible. Where a configured
eligible literal call needs an observation, missing or contradictory evidence
refuses the complete context rather than publishing partial findings.

## Focused evidence and adoption

The final `DECIMAL-FLOAT-READY01.json` binds the exact consumer, producer,
source overlays, parent packet and receipts. It is authoritative for identities
and pass status. Qualification includes eight target/transport models with
56 exact sites, 24 policy/damaged-metadata controls, public CLI/configuration
and physical suppression controls, two inherited-rule checks, exact registry
regeneration and source-patch replay. Twelve full/off compiler comparisons
preserve emitted C and diagnostics across Win64, Win32 and Linux x86-64.

The runtime witness retains each Double as an exact IEEE-754 rational and parses
the corresponding decimal text as a separate rational. Six bounded values run
at O0 and O2, including two equal exact cases and four differing cases per run.
Constructor-selection fixtures use simple bodies solely to test binding and
never stand in for a production decimal implementation. Changed BASIC sources
receive the installed strict text/style review; semantic evidence belongs to
the private pair. No unrelated broad suite is repeated.

Apply the ten-file consumer patch above the sealed inverted-subtraction packet
and adopt the producer contract together. Keep one
`RunDecimalFloatLiteralChecks` dispatcher entry, explicit-only registration,
full native retention and the generated accepted-model requirement. All five
generated registry outputs must reproduce exactly. The dedicated integration
task owns shared composition, combined qualification, installation and inventory
credit. Private completion grants zero inventory credit.

<!-- end of UPSTREAM-DECIMAL-FLOAT-HANDOFF.md -->
