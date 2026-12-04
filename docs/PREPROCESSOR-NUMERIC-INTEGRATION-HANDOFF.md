# Qualified combined candidate, promotion pending

The ruleset .229 candidate is functionally qualified for the bounded integration
scope below. The installed .228 image and semantic compiler remain unchanged.

- Candidate: `C:\fblint\fb_linter_integration_release_candidate.exe`
- Candidate SHA-256: 30D5825DFF80DC899089D588CC8D37F5B151600D5C9E3D45315D36F6DA5F7361
- Semantic compiler SHA-256: 17C0FE049C35EC18764F7A5BB3E40C33D3E763A90F686DCD79E088A00492BE4C

The numeric-context source uses native conditional boundaries and macro
invocation records. Eleven numeric controls passed on the owner build; the
same numeric source is in this candidate. Its fresh composite smoke confirms
that a preprocessor macro stays quiet while continued runtime arithmetic
still reports at 4:26. No compiler change was required.

All twelve prefix controls are accounted for on this exact image: six passing
cases retained from the earlier attempt and six passing remaining controls.
The previous package-prefix failure was a fixture defect. The positive must
use omagui/graphicshape.bi to supply its GUI package context. A separate bare
graphicshape.bi control still expects and receives FBL-INC-009 at 2:7.
The fixture correction preserves every other named case and changes no
product source. No GUI-specific production exception was added.

Fresh native layout smokes pass for Windows with --jobs 4 and the Linux
compiler target; both report the same five expected FBL010 sites. This is
Windows-hosted analysis, not native Linux execution. The unchanged layout
module, main hooks, fixture and controller retain the earlier 52-case and
seven-policy acceptance. Those broader controls were not repeated. No dense
model timing or full-default parity replay was run; performance qualification
remains open.

The peer build's raw qualification flag remains false because an unlinked
permission-modes file changed. The owner verified all 451 reachable project
input pins and found no computed project includes. The explicit exclusion is
in PREPROCESSOR-NUMERIC-INTEGRATION-PEER-ACCEPTANCE01.json. It does not waive
any compiler/model/test failure. Current product inputs still match those
reachable build pins.

Promotion completed: .229 is installed with verified rollback and four passing
installed smokes, including three accepted models and zero operational errors.
E303 is mapped in the CSV and durable generator; 624 entries remain open.
See PREPROCESSOR-NUMERIC-INTEGRATION-COMPLETION01.json. The next qualified
.230 snapshot is documented in PERMISSION-MODES-INTEGRATION-230-HANDOFF.md.

Current qualification: PREPROCESSOR-NUMERIC-INTEGRATION-STATUS02.json.
Historical failures and STATUS01 remain preserved; this handoff supersedes
their promotion blocker.

<!-- end of PREPROCESSOR-NUMERIC-INTEGRATION-HANDOFF.md -->
