' Project: fb-linter Select Case fixtures
' File: test_case_macros.bas
' Purpose: Follow accepted Select structure through macro expansions.
' Responsibilities: Hidden Else, nested closure and compiler-folded expressions.
' This file intentionally does NOT require fblint to evaluate macro text.
#Lang "fb"
#Define HiddenElse ELSE
#Macro CloseSelect()
End Select
#EndMacro
#Define CaseIdentity(value) value
Enum MacroMode Explicit
    FirstMode = 1
    SecondMode = 2
End Enum
Dim As MacroMode ModeValue
Dim As Integer OuterValue, InnerValue
Select Case ModeValue
Case MacroMode.FirstMode
Case HiddenElse
End Select
Select Case OuterValue               ' POLICY: FBL-CASE-012@1
Case 1
    Select Case InnerValue           ' POLICY: FBL-CASE-012@5
    Case 2
    CloseSelect()
Case 2
End Select
Select Case ModeValue
Case CaseIdentity(MacroMode.FirstMode)
Case Else
End Select
' end of test_case_macros.bas
