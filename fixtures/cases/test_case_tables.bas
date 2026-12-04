' Project: fb-linter Select Case fixtures
' File: test_case_tables.bas
' Purpose: Review accepted AS CONST lists after the compiler converts values.
' Responsibilities: Signed limits, calculations, enums, macros and real gaps.
' This file intentionally does NOT infer a jump-table range from source tokens.
#Lang "fb"

Const As Integer NamedTwo = 2
Enum TableMode Explicit
    TableFirst = 1
    TableSecond = 2
    TableThird = 3
End Enum
#Macro SignedCases()
Case -1, 0, 1
    Print "signed macro"
#EndMacro

Dim As LongInt SignedValue
Dim As ULongInt UnsignedValue
Dim As TableMode ModeValue
Select Case As Const SignedValue
Case -1, 0, 1                       ' EXPECT: FBL-CASE-011@1
    Print "signed"
End Select
Select Case As Const UnsignedValue
Case &HFFFFFFFFFFFFFFFDULL, &HFFFFFFFFFFFFFFFFULL, &HFFFFFFFFFFFFFFFEULL ' EXPECT: FBL-CASE-011@1
    Print "unsigned maximum"
End Select
Select Case As Const SignedValue
Case NamedTwo, 7 - 4, 4             ' EXPECT: FBL-CASE-011@1
    Print "converted calculations"
End Select
Select Case As Const ModeValue
Case TableMode.TableThird, TableMode.TableFirst, TableMode.TableSecond ' EXPECT: FBL-CASE-011@1
    Print "resolved enum"
End Select
Select Case As Const SignedValue
SignedCases()                       ' EXPECT: FBL-CASE-011@1
End Select
Select Case As Const SignedValue
Case 2, 4, 8
    Print "real gaps"
End Select
Select Case As Const SignedValue
Case 1 To 2, 3
    Print "already uses a range"
End Select
Select Case As Const SignedValue
Case 1, 2
    Print "only two values"
End Select
Select Case SignedValue
Case 1, 2, 3
    Print "ordinary comparison dispatch"
End Select

' end of test_case_tables.bas
