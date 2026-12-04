# FBL-NUM-062 / Ruff FURB152 mathematical constants

One new explicit rule and its required compiler observations are privately
qualified. Combined composition, acceptance, installation and official inventory
credit remain with the dedicated integration task. No shared build inputs changed.

- Root: `C:\fblint\build\math-constant-work`.
- READY: `MATH-CONSTANT-READY01.json`, SHA256
  `BE43C15AC2BDE166DC3147FD819F24D78A0B4224C5EE2F85C176AD6E98115338`.
- Consumer: `fb_linter.exe`, SHA256
  `DFFB136368A899A1C8E4C2A6B3874C94E69741A6426B627D21F1C82DB6DA1D6E`.
- Producer: `compiler\fbc-math-constant.exe`, SHA256
  `C502CFBE7C477C2A7DA29B83EB5D554E87C56966F600B774EFDCFC307B3B6A9B`.
- Parent READY: logarithm context packet
  `5A51FD88821F9EB23E23E7F2EE758BA823BE9B1850001B65EA96E34BA50B9333`.

Select `FBL-NUM-062` explicitly. The rule reviews written floating approximations
of pi, e and tau only when the compiler proves a canonical mathematical constant
alternative is active at that exact input point. It distinguishes later includes,
undefinition, redefinition, selected Single/Double values and noncanonical or
unavailable replacements. Tau can use a canonical M_TAU or twice canonical M_PI.
Single selection stays explicit; a Single alternative cannot supply a Double
constant. Replacing an approximation can change results, so there is no autofix.

The producer adds `visible-math-constant-inputs`, a versioned point snapshot of
three active MD identities, schema datatypes and native value bits, with a module
closure count. An isolated raw lexer probe obtains one floating token's actual
type/value without expanding macros, executing callbacks or constructing ASTs.
Narrow and numeric ASCII wide definitions are supported. Complex expression
definitions remain unknown alternatives. Exact record layout and limits are in
`COVERAGE.md` and the compiler implementation header.

Apply `math-constant-adoption.patch` to the consumer composition and
`compiler\math-constant.patch` to the corresponding compiler composition. The
consumer has ten thin overlays, eight changed inputs and one new module. The
compiler changes three units and adds two focused headers; RTL is reused.
Compiler preimages are the implicit-index expression/model units and the frozen
coverage producer's macro observer unit. `MATH-CONSTANT-ADOPTION01.json` records
four exact check/apply replay checks and five exact registry outputs.
The actual include graph verifies 744 includes against 683 source candidates;
two inherited unused candidates are explicitly not compiled.

Qualification proves 133 sites in 26 mathematical-policy analyses: all 26 primary
reference literals with 18 positives across five target/transport cases, precise
visibility changes, Single rounding, direct/fallback tau, wrong/integer/function/
callback/infinite/complex alternatives, physical #line origins, separate inline
sites, UTF-8 BOM, both UTF-16/UTF-32 byte orders, QB and ordinary full-model mode.
Three compiler-selected Single variables and matching value witnesses qualify
the precision adaptation. Two existing-rule checks preserve 22 neighboring
findings on older bundles without the new capability.

Sixteen CLI/damage controls pass, including suppression, live export, no rewrite,
missing capabilities/counts/point observations and malformed identities/types/
bits. Damage refuses atomically. Twelve full/off comparisons retain byte-identical
generated C and console diagnostics; parent source recompilation and normalized
baseline relink pass. No numerical-equivalence, runtime-library availability,
Ruff execution or whole-tree acceptance is claimed.

Installed strict text/style lint covers 38 BASIC files with zero errors and one
documented PP-001 warning on the Single-suffixed macro in the precision fixture.
The compiler proves it is one numeric token. Adding protective parentheses would
change that exact test input, so the warning is retained and explained.

The packet retains 65,609,882 bytes before READY metadata; 747,446 bytes of
overwritten export scratch were removed. All 3,372 unique receipt/artifact pins
verify. Three replacement objects are retained for later thin compiler builds.
The new rule requires the new capability; matching producer version strings alone
does not establish a qualified pair. Existing rules still accept older bundles.

Reservation is released. Official inventory credit is zero until integration
accepts the combined pair. The broader medium-worker goal remains active.

<!-- end of UPSTREAM-MATH-CONSTANT-HANDOFF.md -->
