# Const ByRef parameter returns: integration handoff

The existing selected lint FBL-RET-009 now implements the applicable original
clang-tidy bugprone-return-const-ref-from-parameter policy across FreeBASIC
result-producing procedures. This private packet is ready for dedicated
integration. Its original inventory row stays partial until owner acceptance;
no inventory credit or installation is claimed and the global goal stays open.

The original checker, header, tests, documentation and LLVM license are pinned
at `adfd81be40d889d9bf44c0bcaea61b52fc52cbd3` in upstream-sources.json. The canonical written
formal must be ByRef and Const at its value layer, belong to the actual result
procedure and have the exact same type/subtype as its ByRef result. The complete
G signature identifies both that formal and its body variable; identical final
snapshot repetitions are one identity. Conflicts or missing required body links
refuse atomically. Implicit receivers are indexed explicitly and stay excluded.

Direct references and parentheses match. Properties, methods and overloaded
operators are covered alongside functions. BASIC result-variable assignments
also return the same reference and are covered as the language equivalent of a
Return statement. Continued and colon-separated source statements retain exact
physical operand sites. Macro references report the physical invocation. String,
UDT, typedef and pointer qualifier controls preserve compiler-canonical identity;
pointee Const alone does not make a mutable pointer parameter temporary-binding.
Member/index/dereference/address/cast/call expressions and explicit ByVal pointer
returns stay outside the original direct-reference matcher. No alias analysis,
call-site temporary inference or automatic rewrite is claimed.

The original C++ conditional operator can return an lvalue reference. FreeBASIC
IIf cannot be returned by reference in the corresponding function: the compiler
rejects the retained conditional-rejected.bas with error24. This language
boundary is checked rather than interpreting IIf's value result as a reference.
The C++ lifetimebound attribute and rvalue-reference overload exemptions have no
matching FreeBASIC declaration mechanisms. Mutable ByRef overloads remain
distinct and quiet. Potential lifetime advice does not claim that every caller
actually supplies a temporary.

No new compiler fact was necessary. Reuse the existing producer `C:\Nextcloud\games\FreeBASIC_packages\fbc\bin\fbc-semantic.exe`
with SHA256 `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`; no producer copy, compiler rebuild or runtime rebuild
was made. Accepted result-write counts, original expression provenance, complete
formal signatures, compiler types and macro/source receipts provide the proof.
The provider extraction removes the former matcher's now-unused linked traversal
from the other result policies; all four retain identical positive findings.
The new pass avoids invoking their unrelated control-flow analysis when only
FBL-RET-009 is selected.

Qualified identities:

- Consumer BUILD03: `6DEB48F696039EC7FBF48B9DD03F60F9AAB5C78F398D4886BD1E6F206A2FEE1B`.
- Reused producer: `A3F40241D781D2665E35B9C6ABC0A6542F496D4E90F365292D718B97EC4E8D6B`.
- Adoption patch: `625B61B37552758A93FF18267D077542EBD8739F00A9B3293EAAF8A21D3B1948`.

All 43 focused controls pass. Eight native controls cover Win64/Win32/Linux,
GAS64 and binary packets. The main fixture has eleven exact sites; the shape
fixture has six, including both reference assignments in a conditional body.
All 16 healthy, unavailable-capability, missing-result,
missing-formal/body/location, reduced-packet and staleness controls pass; damage
refuses without partial findings. All 12 CLI/explanation,
engine, profile, no-fallback, include, suppression, physical remap, no-fix,
conditional-language-boundary and actual two-root jobs1/4 controls pass. Worker
counts and ordered findings match. Four neighbouring result rules agree exactly
with the prior sealed consumer. Nine affected BASIC files pass installed strict
source lint0/0/0. Lint, registry and adoption count once each in the total.

The generated registry matches 360 providers and 807 IDs. The bounded adoption
patch applies to both captured preimages and current shared source. It changes
the private main include/explanation, existing result provider, new provider,
dispatch, generated catalogue and one RULES.md row. Public rule IDs, selected-only
ownership, engine policy, version and official inventory are unchanged.
BUILD01-02 and NATIVE01 are superseded prototypes, not acceptance evidence.

Dedicated integration owns patch application, combined build/qualification,
installation and inventory credit. Shared implementation inputs, installed
images, peer reservations and prior sealed READY packets were not changed by
this worker. No unrelated broad suite was repeated. Exact source pins and the
bounded artifact manifest are retained in CONST-REF-READY01.json.

<!-- end of UPSTREAM-CONST-REF-RETURN-HANDOFF.md -->
