# FBL-PP-001 native replacement handoff, 2026-10-30

Owner: 01a11122-c112-7b00-9ebe-3a57f9e92562. This packet converts the existing
macro-parentheses rule to compiler-owned definition inputs. It adds zero rule
IDs and grants zero official inventory credit. Dedicated integration owns
composition, combined qualification and promotion. Recursion reservations and
all prior READY packets are preserved.

Private root: `C:\fblint\build\macro-parentheses-work`.
READY: `MACRO-PARENTHESES-READY01.json`.
Parent: catalogue READY `D028FE2631B7E49CDCEC650B8C8A7B5510A7EBFAFA76530F0E7C3E886DE75C01`; apply after its ordered prerequisite chain.
Consumer SHA256: `6029F4EC2068C31C1A020F98C06C513A4AF6D7322E2F417F9F1C796D507202BF`.
Producer SHA256: `51BDDE9DECB177798104A79F26D4BC77E29B678AE492E29D718632803DC62247`.

## Implementation and source authority

The old `CompAdd` emission for FBL-PP-001 is removed. Other macro collectors,
rules and stored facts are preserved. A registered lint provider reads accepted
MD/MT/ML definitions, formal-reference identities and verified physical LOC
sites. It reports active definitions in includes, continued definitions and
single-expression #Macro bodies. Inactive branches contribute no definition.
Redefinition and identical-definition sites retain their actual lifecycles.

This is a preprocessor grouping policy. Its authority is the compiler's parsed
definition graph and native replacement token categories; ordinary typed AST
expressions are not required for an unused macro definition. The compiler query
uses an owned lexer probe, resolves native token classes without expanding
definitions, suppresses duplicate lexer warnings, and restores its parent.
It never evaluates preprocessor callbacks or constructs AST nodes. Formal
references originate in FB_DEFTOK parameter entries, rather than name matching.
A collision-free internal marker preserves each formal through native lexing.
Native sign tokens distinguish expression prefixes from operator fragments.

The consumer checks balanced groups, root operators and unprotected formal
operands. Native numeric atoms fix the old Single-suffix and octal false
positives. A complete witness is mandatory for every accepted definition;
missing or malformed witnesses refuse this rule atomically. No-semantic mode
has no text fallback. An older producer is explicitly refused when semantic
analysis selects this rule. Matching the compiler version string is insufficient.

## Compiler contract

Full models advertise CAP `macro-replacement-tokens`. They contain:

```text
K symbol <symbol-id> macro-replacement-tokens:<MD-id> <escaped-payload>
payload: 1 TAB status TAB token-count TAB formal-count
         [ TAB native-category TAB formal-ordinal-plus-one TAB schema-dtype ]*
K symbol <global-namespace-id> macro-replacement-count:<module-id> <MD-count>
```

Status is `complete` or `unsupported`. Zero formal ordinal denotes a non-formal
token. Datatype uses the existing stable schema mapping, including Single15 and
Double16. The native consumer joins exact MD, MT and module identities, validates
token arity and each formal occurrence against MT, and checks independent count
closure before publishing any findings. Supported snapshots are bounded at
16KiB reconstructed text, 1024 tokens and 256 formals.

Unsupported witnesses preserve uncertainty for callbacks, stringification,
token pasting, variadics, internal multiline replacements, non-ASCII wide text
and resource-limit cases. Statement/declaration bodies and operator fragments
retain conservative grouping scope. The query observes unexpanded replacement
tokens; it does not recursively evaluate aliases. No rewrite is offered.

The inherited independent reader accepts genuine text, binary and UTF-16-source
models. PP-specific witness validation and damaged-input refusals belong to the
native rule provider. There is no new Python-reader patch; the parent's reader
and its prerequisites remain required.

## Qualification

- Seven configurations pass 15 exact sites each: Win64, Win32 and Linux exports,
  GCC/Clang/LLVM frontends, binary serialization and UTF-16 source. All genuine
  models also pass the independent reader. Export checks do not imply target
  linking or execution.
- Two additional findings preserve actual include and #Line physical locations.
- Twelve damaged-witness controls refuse atomically with zero PP-001 findings.
  Seven further controls cover ignore, fix/source preservation, jobs1/4 parity,
  no text fallback, live export and old-producer refusal.
- Four exact generated-C/diagnostic comparisons cover metadata off/on, unused
  definitions and actual scalar/function-like macro expansions. Callback traps
  remain unevaluated. No console-runtime claim is made.
- Forty-nine distinct neighboring NUM-062/NUM-058 sites are preserved. NUM-062's
  32 sites also pass on a freshly exported model from the new producer; that
  complete mathematical fixture has zero new PP-001 warnings.
- Four exact/whitespace-tolerant patch checks pass. Fourteen affected production
  BASIC files pass installed strict text/style lint with zero findings. Five
  intentional fixture files retain 27 reviewed old PP-001 warnings under the
  installed text implementation; the private native expectations are separate.
- The actual consumer build reads 747 includes with zero input drift and zero
  frontend/backend diagnostics. The final independent-reader import closure is
  pinned on three representative model encodings.

## Adoption

`macro-parentheses-consumer.patch` contains eight changed/new production inputs;
`macro-parentheses-compiler.patch` contains two changed compiler units and one
new private implementation header. `MACRO-PARENTHESES-ADOPTION01.json` pins every
preimage and postimage. Unchanged private include ancestors only prevent local
quoted-include shadowing; they are not source changes to apply. Regenerate all
five registration outputs from the reviewed engine policy during composition.

Preserve parent prerequisites. Reconcile patches against current source instead
of replacing newer peer modules with frozen copies. Qualify the combined exact
pair before shared acceptance, inventory credit or installed promotion. This
worker made no shared production-input or installed-image changes and ran no
unrelated broad suite.

Original clang-tidy source, fixture and license are pinned in UPSTREAM-CLANG.json
at LLVM commit `cd3a2657c7193abbdba4620649ff5b8f7409e47a`. Sources:
[check documentation](https://clang.llvm.org/extra/clang-tidy/checks/bugprone/macro-parentheses.html),
[pinned implementation](https://github.com/llvm/llvm-project/blob/cd3a2657c7193abbdba4620649ff5b8f7409e47a/clang-tools-extra/clang-tidy/bugprone/MacroParenthesesCheck.cpp).

The global goal remains active. This worker reserves no successor target.
