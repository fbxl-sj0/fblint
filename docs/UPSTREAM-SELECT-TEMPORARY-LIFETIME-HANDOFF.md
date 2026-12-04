# SELECT temporary-lifetime applicability assessment

State: ready for dedicated integration's disposition review. No new rule is
implemented. The provisional FBL-LIFE-006 reservation is released unused.

The pinned Clippy checker `significant_drop_in_scrutinee` warns about resource
temporaries whose Rust lifetime extends through a match or similar construct.
Its suggested extraction shortens that lifetime before branch work. Reference:
[original checker](https://github.com/rust-lang/rust-clippy/blob/cc7cd2775187b6bef8e97737e96eee17432fbb00/clippy_lints/src/matches/significant_drop_in_scrutinee.rs).
The checker and its licenses are retained in
`build/select-temporary-lifetime-work/upstream/PIN01.json`.

The equivalent native SELECT hazard was not found. The actual FreeBASIC
producer, SHA-256
`4168AE88B134115D26BC5B9AECCF84E3C1B5F2FA2A12CF22BD665CE2EA620F63`,
compiled and ran seven focused Win64/GCC/fb cases. All six expression temporaries
were destroyed before selected branch work, including field access, method
call, SELECT CASE AS CONST, a temporary argument, a string-returning helper and
the native EXTENDS ZSTRING conversion. A named-local control remained alive
until its declared SCOPE ended. Trace D is the actual user destructor; B is
branch work; E is after END SELECT. Exact traces, compile/link/run statuses and
image/object/model pins are in
`build/select-temporary-lifetime-work/SELECT-TEMPORARY-RUNTIME01.json`.

The private producer compiled the BASIC source to an object. Its historical
driver expects a different SDK library layout, so the installed SDK driver
linked that actual object. The installed driver did not recompile the BASIC.
The initial link-layout failure and rejected ordinary UDT selector experiments
are retained separately. Ordinary UDTs with a general CAST are not implicitly
native string-backed SELECT selectors; EXTENDS ZSTRING is a separate path.

Current compiler source inspection supports the traces. Normal and AS CONST
SELECT evaluate the selector through astAdd(). astUpdate() appends registered
expression-temporary destructors at the end of that statement. The SELECT
scope preserves selector comparison storage, which is a scalar or string, not
the user resource temporary used to compute it. Source excerpts and whole-file
digests are in `LOWERING-EXCERPTS01.json`. They are explicitly current-checkout
observations, not a claim that all source files match the historical producer.

The exported model retains seven native SELECT input records and destructor
operations, recorded in `MODEL-OBSERVATIONS01.json`. However, the sealed parent
consumer refused that export with `model-invalid`: exit 2, one operational
error and zero findings. `PARENT-MODEL-ACCEPTANCE01.jsonl` preserves the refusal.
No accepted-model result or LIFE-005 regression result is claimed. This
disposition rests on actual execution and native lowering, not on a linter
silently treating the refused model as clean.

Installed strict source lint covered the one owned BASIC fixture with zero
errors, warnings or informational findings. `SELECT-TEMPORARY-ASSESSMENT01.json`
records the exact commands and limits. The only stdout writer is the explicit
executable trace protocol.

Proposed disposition: not applicable to native SELECT expression temporaries
for this producer and language scope. Existing named-local lifetime tightening
belongs to FBL-LIFE-005, whose separate qualification is unchanged. This does
not claim universal behavior across compiler versions, pointer escape safety,
Rust iterator support, or complete lifetime analysis.

No compiler/linter implementation, registration, default, installed executable
or inventory row was changed. Dedicated integration owns the disposition and
any inventory update. Manifest: `SELECT-TEMPORARY-READY01.json` in the private
root. No implementation credit is requested.

<!-- end of UPSTREAM-SELECT-TEMPORARY-LIFETIME-HANDOFF.md -->
