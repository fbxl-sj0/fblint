<!--
    Project: fb-linter namespace audit
    File: ANONYMOUS-HEADER-EVIDENCE-091.md
    Purpose: Correct unsupported exclusions using actual FreeBASIC linkage.
    Responsibilities: Native observations, upstream aliases and remaining policy work.
    This file intentionally does NOT claim a compiler fix or a completed rule.
-->
# Anonymous namespaces in FreeBASIC headers

The .090 inventory incorrectly excluded the anonymous-header check and its
three aliases. FreeBASIC accepts unnamed `Namespace` blocks. Different C++
ODR and inline/template semantics do not remove the useful native header
policy. The four entries are reopened as deferred, not counted as implemented.

The canonical
[misc-anonymous-namespace-in-header check](https://raw.githubusercontent.com/llvm/llvm-project/main/clang-tools-extra/clang-tidy/misc/AnonymousNamespaceInHeaderCheck.cpp)
matches an anonymous namespace in a header. Its
[CERT](https://clang.llvm.org/extra/clang-tidy/checks/cert/dcl59-cpp.html),
[Fuchsia](https://clang.llvm.org/extra/clang-tidy/checks/fuchsia/header-anon-namespaces.html)
and [Google](https://clang.llvm.org/extra/clang-tidy/checks/google/build-namespaces.html)
names are aliases, not different analyses.

## Observed native behavior

All seven probe sources under `docs/namespace-proof-091` use the fixed compiler
SHA256 `83166DEAB34BAB87AE9538ADA337FAE61B1C652BED53ECD355675EF5C6D30160`
and GCC backend. FBC was not modified or rebuilt.

The public header defines a routine and module constructor inside an unnamed
namespace. One consuming module links and actually prints `anonymous-public: 7`
before `namespace-main`. Two independently compiled consuming modules fail to
link: both expose `LABEL$2::HEADERREAD()`, and the linker reports a multiple
definition. The unnamed namespace does not automatically give that routine
private linkage.

The control header explicitly declares its routine Private. Two independent
modules link and run successfully. They print `anonymous-private: 7` twice
before `namespace-main`, proving separate header initialization in this program.
This does not prove every anonymous header unsafe. It does establish a useful
opt-in restriction, and it prevents treating anonymous scope as implicit
privacy. No C++ undefined behavior or ABI rule is imported.

namespace-native-proof-091.json records actual native exit statuses, observed
output and unchanged source/log pins. The helper's initial console projection
selected properties from an ordered dictionary and displayed nulls; the saved
JSON contains the real values and was read and independently verified.
Seven probe roots lint with zero errors and four reviewed advisories. A broader
compiler source snapshot and native Linux execution are not qualified here.

## Remaining implementation

A native consumer must identify actual unnamed namespace declarations and
their header ownership, not recognize an internal LABEL prefix. Generated and
included declarations need honest source anchors. Named namespaces, ordinary
Scopes and module source need quiet controls. Header policy should remain
separate from proving a cross-module duplicate symbol or initialization defect.
Neither declaration spelling alone nor a missing visible caller proves linkage.

The four corrected entries remain deferred until that consumer is implemented
and verified. No automatic rewrite to Private or a named namespace is offered.

Guarded cleanup of four object files and two small current probe executables
was rejected by execution policy. Those six files, totaling 217,650 bytes,
remain untouched. No alternate removal mechanism, binary archive chain or
whole-linter generated C dump was created. Sources and compact logs remain
the durable evidence.

<!-- end of ANONYMOUS-HEADER-EVIDENCE-091.md -->
