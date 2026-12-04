' Project: fb-linter regression tests
' File: namespace_comments_probe.bas
' Purpose: Exercise native namespace closing-comment ownership.
' Responsibilities: Missing, matched, nested, dotted and anonymous scopes.
' This file intentionally does NOT execute application code or choose audit totals.
#lang "fb"

Namespace Missing
    Dim As Integer ItemValue
End Namespace

Namespace Matched
    Dim As Integer ItemValue
End Namespace ' namespace Matched

Namespace Wrong
    Dim As Integer ItemValue
End Namespace ' namespace Different

Namespace Outer
    Namespace Inner
        Dim As Integer ItemValue
    End Namespace ' namespace Inner
End Namespace ' namespace Outer

Namespace Qualified.Leaf
    Dim As Integer ItemValue
End Namespace ' namespace Qualified.Leaf

Namespace
    Dim As Integer ItemValue
End Namespace ' anonymous namespace

' end of namespace_comments_probe.bas
