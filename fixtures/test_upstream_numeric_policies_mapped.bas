' Project: fb-linter upstream numeric fixtures
' File: test_upstream_numeric_policies_mapped.bas
' Purpose: Require physical diagnostics after logical filename/line remapping.
' Responsibilities: Native operator and macro invocation anchors.
' This file intentionally does NOT execute exceptional arithmetic.
#lang "fb"
#line 400 "generated-policy.bi"
#define ChangeSign(value) ((value) * -1.0)
Sub ReviewMapped(ByVal Item As Long, ByVal RealItem As Double)
    Dim As Long NumberResult = Item \ 2 ' EXPECT: 027,039; AT: \
    NumberResult = Item Mod 2 ' EXPECT: 039; AT: Mod
    Dim As Double RealResult = RealItem * -1.0 ' EXPECT: 036; AT: *
    RealResult = ChangeSign(RealItem) ' EXPECT: 036; AT: ChangeSign
    RealResult = 0.0 / 0.0 ' EXPECT: 032; AT: /
End Sub
' end of test_upstream_numeric_policies_mapped.bas
