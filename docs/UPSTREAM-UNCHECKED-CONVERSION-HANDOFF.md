# Unchecked C string conversions: FBL-STR-013

Medium implementation worker handoff, 2026-10-24. Qualified private expansion,
pending dedicated integration's composition and combined acceptance. No upstream
inventory credit, unrestricted completion, installation or automatic rewrite is
claimed.

The three-file adoption patch is
`build/unchecked-conversion-completion-work/unchecked-conversion-adoption.patch`
(`9A3AEFC21F2A1AEED6A0570D899E70A926F09F0DD3E5EAEB5BD34159D339102A`).
It adds `src/fb_linter_unchecked_c_conversions.bi`, stages its findings together
with existing VAL/cast findings in `fb_linter_string_conversion_rules.bi`, and
updates the STR-013 explanation in `fb_linter.bas`. It applies exactly to the
captured preimages and passes a read-only `git apply --check` against the shared
tree at handoff preparation. Integration must recheck current inputs and merge
the explanation into its current main file instead of copying the private
source snapshot over shared work.

Consumer SHA256:
`028E959F06E88E1509787DFD7997A6D39ABE2809A5B7FD9E06B801E8F222D40E`.
Existing producer, reused in place:
`build/return-copy-completion-work/fbc-return-copy.exe`, SHA256
`B723810328D93B7B7D24919CA9B2EF7B146585ADD33209C0E5892E63386CA137`.
Its prerequisite `RETURN-COPY-READY01.json` is pinned as
`716F9EAA164C03A54DA40AB4AF6DADBB509D2C396F0ACA26779D335CB53B02AE`.
No compiler, reader, registry, policy or runtime source was changed.

## Original rule and semantic implementation

Original LLVM rule `bugprone-unchecked-string-to-number-conversion` and CERT
alias `cert-err34-c` were read from revision
`dc3e2624849a453d7961384d9dd2cb07a38e29dd`. Seven original checker, test,
documentation, format API and license files are retained under `upstream/`;
`upstream-sources.json` records their URLs, sizes and SHA256 identities.

The implementation checks compiler-selected direct external C identities for
atoi, atol, atoll, atof, scanf, sscanf, fscanf, vscanf, vsscanf and vfscanf.
Canonical linkage, absence of a local procedure body, calling convention,
result signedness/width, char-pointer formals, fixed counts and vararg/va_list
modes must agree. Target facts distinguish C long from pointer-sized INTEGER.
Same-named user bodies and ABI-incompatible declarations are quiet.

Scanf classification consumes actual compiler-valued constant character units
or selected immutable narrow literal bytes, terminating at the first NUL.
It handles standard integer and floating conversions, lengths, field widths,
positional argument indexes, assignment suppression, literal percent signs and
scansets, including leading literal closing brackets and percent characters
inside a set. Invalid or unsupported prefixes are refused before subsequent
conversion advice. Suppressed conversions and `%n` do not qualify. The first
assigned numeric conversion determines the message, following the original
checker's first problematic conversion policy. Checking a scanf match count
does not prove range safety, so that check does not suppress the finding.

The existing STR-013 selector does not request the optional legacy contract
projection. Every new query therefore uses the accepted schema index directly;
it must not silently depend on ContractNodes or ContractSymbols being populated
by a different selected rule. Existing shared native-call and string-value
helpers suffice. Six required capabilities are checked explicitly. Physical
statement-opening locations preserve macro, include, suppression and #Line
ownership. Findings are staged before publication; missing required facts or
locations produce an operational error without partial findings.

## Focused evidence

All 46 focused controls pass, with four separate adoption checks and strict
source lint over ten authored BASIC files at zero errors, warnings and info:

| Receipt | Controls | Evidence |
| --- | ---: | --- |
| BASELINE | 2 | Installed consumer reports zero on both C probes. |
| NATIVE | 3 | Eight exact C-family sites on Win64, Win32 and Linux. |
| FORMS | 3 | Eight exact macro, va_list and constant-format sites on all three targets. |
| GRAMMAR | 3 | Seventeen assigned numeric sites and thirteen quiet grammar controls per target. |
| ENCODINGS | 2 | UTF-8 BOM and UTF-16 retain the eight exact forms sites. |
| PROTOCOL | 8 | Live producer, binary model, disabled semantics, analyzer exclusion, non-writing fix, suppression, include and #Line. |
| CONTRACTS | 12 | Six unavailable capabilities, missing argument/formal/node/type/location facts and stale source refuse atomically. |
| NEIGHBORS | 10 | Existing VAL/cast output and FBL-FMT-004/005/006/007 remain identical; explanation includes the new contract. |
| PARALLEL | 2 | Actual two-root jobs 1/4 runs agree on sixteen findings. |
| RUNTIME | 1 | Safe native parsing counterexamples print UNCHECKED_CONVERSION_RUNTIME_PASS and exit zero. |

The three static probes have 33 reviewed C conversion sites on every target.
Only Win64 is executed; Win32 and Linux results are semantic-model evidence.
The runtime harness proves trailing-input acceptance, zero/error ambiguity,
scanf match-count limitations and explicit strtol end-position reporting. It
does not execute overflow, invalid varargs, va_list fixtures or interactive input.

Every receipt agrees on the final consumer identity. All 723 receipt input pins
verify. Sixteen shared source files changed independently after the snapshot,
including integration-owned main, dispatch, policy and semantic readers. None
was overwritten. The snapshot is build evidence, not an adoption overlay.
The final READY manifest records bounded private cleanup and retained sizes.

## Limits and integration ownership

Dynamic formats, arbitrary format-pointer arithmetic, nonstandard library
format extensions, indirect wrappers and aggregate-by-value va_list ABIs remain
outside this expansion. Standard malformed formats stay quiet here; existing
C format rules retain their independent policies. No arbitrary user parser,
whole-program validation flow, range proof or rewrite is inferred.

Dedicated integration owns conflict-safe composition with the prerequisite
producer, current reader compatibility, combined qualification, scoped inventory
credit and installation. Preserve every peer reservation and sealed READY
packet. No unrelated broad suite was run.

<!-- end of UPSTREAM-UNCHECKED-CONVERSION-HANDOFF.md -->
