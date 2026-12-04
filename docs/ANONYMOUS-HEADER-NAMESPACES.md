<!--
    Project: fb-linter upstream audit
    File: ANONYMOUS-HEADER-NAMESPACES.md
    Purpose: Document the qualified compiler-owned anonymous namespace policy.
    Responsibilities: Parser facts, header identity, configuration and limits.
    This file intentionally does NOT claim C++ linkage or full audit completion.
-->
# Anonymous namespaces in headers

`FBL-INC-014` is selected explicitly or by the style profile, not the normal
strict profile. It implements the useful FreeBASIC counterpart of LLVM's
[misc-anonymous-namespace-in-header](https://clang.llvm.org/extra/clang-tidy/checks/misc/anonymous-namespace-in-header.html).
[cert-dcl59-cpp](https://clang.llvm.org/extra/clang-tidy/checks/cert/dcl59-cpp.html),
[fuchsia-header-anon-namespaces](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/header-anon-namespaces.html)
and [google-build-namespaces](https://clang.llvm.org/extra/clang-tidy/checks/google/build-namespaces.html)
are aliases. This closes four inventory entries with one tested policy.

## Parser input and compatibility

Full models now advertise `namespace-declaration-inputs`. Every namespace block
has one `namespace-declaration:<block-id>` property on its statement owner. Its
payload contains the opening statement, selected namespace symbol and canonical
named/anonymous flag. Qualified openings have one property for each nested
block; reopened scopes retain each occurrence. The parser's actual grammar
branch supplies the flag before entering the scope, without changing symbol
selection or generated code.

The native extension is limited to `parser-compound-namespace.bas`,
`semantic-constructs.bas/.bi` and the capability table in `semantic-model.bas`.
Its wire contract is documented in the compiler's `doc/compiler-semantic-model.md`.
These are the compiler changes to carry to other consumers. Compact exports
omit these facts and mark the capability unavailable. Old producers remain
readable; explicitly requested namespace advice refuses unavailable evidence.

Neither reader guesses from generated LABEL names, absent declaration bindings
or statement endpoints. The earlier `.092` macro counterexamples are retained.
Readers validate identities, selected namespace class, module ownership,
duplicate properties and complete namespace block coverage with bounded work.

## Physical header policy

`--anonymous-header-extensions bi;inc` is the default. The config key is
`anonymous-header-extensions`, with a quoted semicolon-separated string.
Matching is case-insensitive and uses the entire final suffix. A leading dot
is accepted; an empty entry explicitly includes extensionless headers. Paths,
wildcards, invalid suffix characters and excessive input lengths are rejected.

Header identity comes from the verified physical source, not a logical `#Line`
filename. This is an intentional FreeBASIC adaptation of the upstream presumed
location policy. Macro openings report at their physical invocation. A macro
defined in a header but invoked in a BAS file is not a header opening; a macro
defined in a BAS file but invoked in a header is. Include/pragma-once guards
do not exempt an anonymous opening that the compiler actually parsed.

Standalone BI files remain text-only without a BAS compilation root. Included
headers are checked through accepted BAS roots. Shared physical findings are
deduplicated and actual source-local suppressions are honored. There is no fix:
moving declarations can change lookup, initialization and exported symbols.
FreeBASIC does not promise C++ anonymous-namespace internal linkage.

## Qualified checkpoint .143

`UPSTREAM-AUDIT-NAMESPACE-QUALIFICATION.json` pins the images, source-read boundary
and test results. Fifty product cases pass on Windows and Linux frontend
configurations, three namespace-supporting dialects plus a quiet QB control,
five BOM encodings, macro origins, continuations, suffix configuration, remapping,
suppression and damaged-model refusal. The same image passes 29 post-tested-loop,
24 default-call and 51 named-namespace cases plus the product CLI suite.

Seventeen native compiler controls pass across GCC, Clang, LLVM and gas64.
Disabled, full and both compact exports produce identical backend output;
full/off diagnostics match. Twelve damaged fact shapes are rejected per backend,
and an older producer without the new properties remains readable.

The installed `.099` linter is unchanged. This is scoped qualification, not
native Linux execution or a full-tree release. A later header-import reader
change expects a capability absent from this pinned compiler image; the broader
contract failure is recorded separately. The older migration image fails the
newer header-policy fixture for a different reason, so it is not an identical
error baseline.

`audit-tools/build-candidate.ps1` records source hashes at FBC's handoff to GCC.
Unrelated files need not remain unchanged while GCC optimizes already emitted C.
The generated C is hashed at that boundary and removed by the successful driver,
not archived. Later drift is reported separately; the moving tree is not claimed
to be qualified by the frozen image.

<!-- end of ANONYMOUS-HEADER-NAMESPACES.md -->
