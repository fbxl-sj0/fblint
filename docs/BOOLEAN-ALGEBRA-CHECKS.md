<!--
    Project: fb-linter
    File: BOOLEAN-ALGEBRA-CHECKS.md
    Purpose: Explain compiler-owned negation and Boolean simplification checks.
    Responsibilities: Policies, type/effect constraints and verification scope.
    This file intentionally does NOT promise automatic source rewrites.
-->

# Compiler-owned Boolean algebra

Ruleset 2026.10.051 replaces three physical-line approximations with a shared
schema-27 operand consumer and adds three independent negation checks. All six
checks require explicit selection, even with the strict profile. FBC is not
changed or rebuilt.

## Independent policies

`FBL-BOOL-020` finds neutral Boolean constants, repeated stable local values
and bounded absorption trees. And/AndAlso with True and Or/OrElse with False
retain the other value. Xor, Eqv and Imp have corresponding identity or
inversion forms. Constant identity comes from compiler values, not the name
of the constant. Calls, properties, indices, casts and compound values retain
one evaluation. A repeated atom is accepted only for a compiler-bound local
Boolean load, optionally negated; shared, static, ByRef and external storage
are not equated.

The absorption subset accepts complementary built-in operators from the same
family, such as `a And (a Or b)` or `a AndAlso (a OrElse b)`. The matching atom
may occur anywhere in a nested tree of the complementary operator, up to a
64-level traversal bound. Every leaf must be a compiler-bound local Boolean
load, optionally negated; the repeated atom must keep the same binding and Not
parity. This keeps the removed tree free of calls, fields, indices, aliases
and overloads. Mixed eager/short-circuit pairs and other operator trees remain
quiet. Result-type advice retains the original expression type.

Short-circuit operators test truth rather than preserve a raw numeric value.
For example, removing True from `flags AndAlso True` cannot return `flags`
unchanged when its value is 1 or 2. The advice uses CBool and preserves the
complete expression's type. Pointer truth uses a full-width null comparison:
this compiler rejects CBool(pointer). No UDT truth-conversion overload is
assumed to behave like a built-in scalar cast.

`FBL-BOOL-021` finds Not around a built-in comparison when an inverse is valid.
All six integral comparisons are supported, as are built-in string/pointer
comparisons and floating equality/inequality. Calls, fields, indices and
compound operands do not need to be simple identifiers. Their order and
evaluation count are retained. Ordered floating comparisons stay quiet:
`Not (nan < limit)` and `nan >= limit` differ when the value is unordered.
Overloaded comparisons are not assumed to implement inverse pairs.

`FBL-BOOL-023` reports a constant logical outcome without claiming that all
evaluations can be deleted. Annihilators can have calls or shared operands;
complementary/repeated atoms still need stable local binding evidence. Eager
And/Or and short-circuit AndAlso/OrElse are kept distinct. In particular,
`call() AndAlso False` evaluates the call, while `False AndAlso call()` does not.
Both constant operands are also checked after compiler folding.
Short-circuit constant truth follows exact integral values and floating bits,
including negative zero. Non-normalized integer bitwise masks are not treated
as Boolean operands.

`FBL-BOOL-030` finds two nested built-in Not operators, through parentheses.
Not is bitwise in FreeBASIC. Byte/Short promotion and floating-to-integer
conversion must therefore be retained when the operators are removed.
QB can suppress narrow-integer promotion; the advice uses observed types,
not a dialect-independent assumption that every Byte is promoted.
The advice uses `Cast(TypeOf(original expression), value)` when the value's
type differs from the original result, with __Cast/__TypeOf in QB. TYPEOF is
unevaluated, so this does not duplicate a call or property evaluation.
Overloaded Not is excluded.

`FBL-BOOL-031` finds paired negations of normalized Boolean operands and offers
the corresponding De Morgan form. And pairs with Or; AndAlso pairs with
OrElse. Operand order, eagerness, short-circuit behavior and result type must
remain unchanged. Calls can occur on either side because this transformation
does not eliminate or duplicate their evaluation. Raw integer bit masks and
overloaded operators remain quiet. This policy is independent of the neutral
operand and constant-result checks at the same site.

`FBL-BOOL-032` separately reports Not around an ordered built-in Single/Double
comparison. NaN makes both ordered comparisons false, so the negation accepts
the unordered case. The message asks for that behavior to be explicit and
does not recommend the invalid opposite comparison. Equality/inequality,
integral/pointer comparisons and overloaded ordering are not this policy.
This is the useful FreeBASIC analogue of Clippy neg_cmp_op_on_partial_ord,
not another mapping to the inverse advice in FBL-BOOL-021.

## Compiler evidence and failure behavior

EX supplies parser-owned operator/operand identity even after FBC folds or
inverts its AST. NT supplies types; C supplies needed constant values; OWN/ST
supplies statement ownership; the accepted model's Q record supplies dialect.
Physical built-in comparison, Not and logical O sites require exact EX
receipts. Extra enclosing call observations do not require invented operators.

Included bodies and continuations use actual compiler sites. Macros use the
existing typed preprocessing replay, with statement/type/AST frames checked
before expanded observations can produce findings. Their reporting site is
the original invocation statement. Source text filters only decide whether a
replay query is needed; they do not prove a diagnostic.

The existing limits are 250,000 expressions/operators/statements, 16 MiB of
receipt keys and one million receipt probes. The algebra consumer separately
shares a one-million-step grouping/atom traversal budget. Missing needed
receipts and exhausted budgets fail analysis before staged family findings
are published. Older producers retain the old physical recovery for the three
existing checks, not invented support for the new rules.

## Tests and remaining scope

`test_boolean_algebra.ps1` checks independently reviewed operator/statement
markers, six encodings, Windows/Linux selections, win32/win64/Linux models,
three legacy dialects, selection/ignore behavior, suppressions, renamed
variables, multiple roots and damaged EX/NT/C/OWN/Q receipts. Native FB/QB
fixtures check values, overload selection, widths and evaluation counts.
The FB fixture also demonstrates the NaN counterexample and pointer truth
without narrowing an address whose low byte is zero. The `.341` nested
absorption extension has no new behavior fixture; this section's fixtures
record earlier coverage and do not qualify that extension.

General Boolean minimization, absorption across other operator trees or
through aliases, arbitrary expression equivalence, and a transitive
purity/alias/concurrency model are not claimed. These are review warnings, not
automatic fixes. Source-only analysis cannot establish the new compiler-owned
propositions.

## Upstream references

The relevant primary rule definitions are
[clang-tidy readability-simplify-boolean-expr](https://clang.llvm.org/extra/clang-tidy/checks/readability/simplify-boolean-expr.html),
[Pylint R1726](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/simplifiable-condition.html),
[R1727](https://pylint.pycqa.org/en/latest/user_guide/messages/refactor/condition-evals-to-constant.html),
[Pylint C0117](https://pylint.pycqa.org/en/latest/user_guide/messages/convention/unnecessary-negation.html),
[Ruff SIM201](https://docs.astral.sh/ruff/rules/negate-equal-op/),
[SIM202](https://docs.astral.sh/ruff/rules/negate-not-equal-op/),
[SIM208](https://docs.astral.sh/ruff/rules/double-negation/),
[SIM220](https://docs.astral.sh/ruff/rules/expr-and-not-expr/),
[SIM221](https://docs.astral.sh/ruff/rules/expr-or-not-expr/),
[SIM222](https://docs.astral.sh/ruff/rules/expr-or-true/),
[SIM223](https://docs.astral.sh/ruff/rules/expr-and-false/),
[Clippy nonminimal_bool](https://rust-lang.github.io/rust-clippy/master/index.html#nonminimal_bool)
[overly_complex_bool_expr](https://rust-lang.github.io/rust-clippy/master/index.html#overly_complex_bool_expr)
and [neg_cmp_op_on_partial_ord](https://rust-lang.github.io/rust-clippy/master/index.html#neg_cmp_op_on_partial_ord).
The FreeBASIC type and effect constraints above are adaptations, not claims
that Python or Rust evaluation semantics apply here.

<!-- end of BOOLEAN-ALGEBRA-CHECKS.md -->
