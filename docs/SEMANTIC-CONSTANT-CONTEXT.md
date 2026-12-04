# Semantic constant context

File: SEMANTIC-CONSTANT-CONTEXT.md

`src/fb_linter_semantic_constant_context.bi` proves that a scalar constant
can be discarded without losing evaluation. It consumes compiler facts, not
a second BASIC evaluator or source-name pattern.

The caller owns a row-indexed cache and its accepted model epoch. Cache states
are unvisited, unproved and proved constant-only. A bounded iterative postorder
walk checks original operand identities and module ownership before following
an edge. Children must have earlier identities. Model reset, invalid scratch
or failed traversal invalidates the published epoch. Cache hits still consume
work. The shared budget helper rejects zero, negative and signed-minimum entry
before subtraction, without wraparound.

A native scalar AST CONST with no original operation is a constant leaf,
including named and enum constants. When an original operation exists, every
evaluated original child must itself be constant-only. Built-in numeric unary,
binary, cast, grouping and unary-intrinsic operations may contribute proof.
Unknown operation families do not. Calls, writable variables, dereferences
and conditional evaluation are not assumed pure because their final value
looks constant. Native C values and exact NT types remain separate facts.

The first consumer is FBL-NUM-028. It checks selected neutral operands, exact
result/replacement types and unchanged constant snapshots when selection did
not change type. Its storage contract comes from
[semantic value context](SEMANTIC-VALUE-CONTEXT.md). No source rewrite is made.

For constant remainder identities, the compiler's folded result must equal
the retained constant operand. This avoids a host-side Abs of signed minimum,
an unsigned-to-signed overflow or an independent implementation of BASIC
conversion and division rules. Full-width unsigned masks are compared as
canonical native payloads for the target width, not parsed into host Integer.

The provider does not close every algebra or cast rule. Each consumer still
needs its own value, type, evaluation, origin and product qualification.

<!-- end of SEMANTIC-CONSTANT-CONTEXT.md -->
