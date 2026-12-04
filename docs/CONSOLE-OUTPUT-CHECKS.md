<!-- Project: fb-linter; File: CONSOLE-OUTPUT-CHECKS.md -->

# Console-output policy

FBL-IO-021 is an explicitly selected project restriction. No profile enables
it automatically. Console programs, tests and command-line tools normally
need output, so this is advice to use where the project forbids direct output.

```powershell
& '.\fb_linter.exe' --select FBL-IO-021 --require-semantic --honor-suppressions program.bas
```

The rule requires the complete accepted schema-27 model. Actual runtime CALL
nodes and runtime-origin procedure identities establish the output operation.
Exact known link aliases identify PRINT, `?`, WRITE, SPC/TAB and PRINT USING
output families, including native WString and UString forms. Taking an address
or declaring a similarly named procedure does not establish a call.

The file number belongs to canonical formal slot zero. It is not the first
physical node in the reversed ARG list. The consumer validates all arguments
and the known small runtime signature, then checks that the stream value is
a compiler-confirmed integer constant zero. PRINT USING initialization owns
only a format, so it cannot establish output to any stream.

Examples:

```freebasic
Print "console"           ' review
? 123                     ' review
Print #0, "console"       ' review
Print Using "##"; 12      ' review
Write "console"           ' review
Print #1, "file"          ' not console stream zero
Print #-1, "printer"      ' not console stream zero
Dim stream As Long = 0
Print #stream, "unknown"  ' no local-flow assumption
```

FBC's file-handle conversion maps logical zero to the screen/console handle,
not necessarily to an OS stdout descriptor on every backend. This policy does
not follow C printf/fwrite, wrappers, procedure pointers, output hooks, or
handles opened on CONS/ERR. It does not claim portable stderr detection.
LPRINT uses printer output. Even where USING shares output helpers with PRINT,
its nonzero printer stream remains excluded.

There is one review site per parser-owned output statement, even if lowering
creates many typed calls. The site is its physical opening token, including
`?`, or the physical invocation of a generating macro. Two statements on the
same line remain distinct. Multiple generated statements at the same macro
invocation are deduplicated by the normal publisher. This is a statement
anchor, not a fabricated range on a generated runtime helper name.

All contributing source files must still match their compiler-exported bytes
and digest before publication. Declared encodings are decoded for suppression
comments and physical UTF-16 reporting columns. Missing call ownership,
argument evidence, source identity or physical macro ancestry refuses the
selected analysis atomically rather than publishing a partial set of sites.

Intentional output uses the normal explicit site suppression:

```freebasic
' FB-LINTER: DISABLE-NEXT-LINE FBL-IO-021
Print "intentional output"
```

The primary upstream restriction recognizes actual Rust std print macros,
with a configured allowance for Rust test contexts and a Rust build-script
crate exception. FreeBASIC has neither compiler identity. Filename or
procedure-name guesses would create false exemptions, so they are not used.
Native tests and tools use explicit project selection and real suppressions.
See the [Clippy implementation](https://github.com/rust-lang/rust-clippy/blob/master/clippy_lints/src/write/mod.rs).

## Verification

`test_console_output.ps1` compares exact independently marked sites against
real native frontends, including six source encodings, physical remapping,
supplementary characters, included bodies, macros, typed output and dialects.
It also supplies altered copies of genuine models to verify atomic refusal.
Native controls compile only; no output, file handles or external devices are
executed. Windows-hosted Linux-target frontends are not native Linux execution.

Ruleset .098 remains isolated in the SSD audit tree until its fixed-image gate
is qualified and the concurrent installed-source changes are merged. FBC and
the installed tools are not changed here. The qualification receipt, when
generated, records exact case counts, dependency hashes and remaining backlog.

The final fixed-image gate passed all 18 affected suites. Its dedicated console
suite passed 63 cases and 32 independent native frontends. All typed USING
families, nonzero CONS/ERR handles, an empty output set and 512 distinct sites
were included. Source lint found zero errors across four changed roots and
three native-control roots; existing advisories are reviewed in the receipt.

During that gate, the shared C: images were externally replaced with FBC
1.20.4-3 and linter ruleset .086. This receipt qualifies the unchanged E: images,
not those new shared images or an installed release. Integration remains pending.

<!-- end of CONSOLE-OUTPUT-CHECKS.md -->
