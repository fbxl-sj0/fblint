' Project: fb-linter declaration regression tests
' File: test_declaration_repetitions.bas
' Purpose: Distinguish exact native repetitions from contract refinements.
' Responsibilities: Alias equivalence, extern rank changes and macro reporting.
' This file intentionally does NOT link unresolved external declarations.
#Lang "fb"

Extern ScalarValue As Long
Extern ScalarValue As Long ' EXPECT: FBL-DECL-030@ScalarValue
Dim Shared ScalarValue As Long
Type NumberAlias As Long
Type OtherLong As Long
Type NumberAlias As OtherLong ' EXPECT: FBL-DECL-030@NumberAlias
Type FixedAlias As String * 4
Type FixedAlias As String * 8
Type FixedAlias As String * 4 ' EXPECT: FBL-DECL-030@FixedAlias

Extern RankValue() As Long
Extern RankValue(Any) As Long
Extern RankValue(Any) As Long ' EXPECT: FBL-DECL-030@RankValue
Extern FixedValue(0 To 3) As Long
Extern FixedValue(0 To 3) As Long ' EXPECT: FBL-DECL-030@FixedValue

#Define REPEAT_ALIAS Type NumberAlias As Long
REPEAT_ALIAS ' EXPECT: FBL-DECL-030@REPEAT_ALIAS
#Define REPEAT_EXTERN Extern ScalarMacro As Long
REPEAT_EXTERN
REPEAT_EXTERN ' EXPECT: FBL-DECL-030@REPEAT_EXTERN

Declare Sub FirstProcedure(ByVal Value As Long)
Declare Sub OverloadedProcedure Overload(ByVal Value As Long)
Declare Sub OverloadedProcedure Overload(ByVal Value As String)

Namespace AnotherScope
    Type NumberAlias As Long
    Extern ScalarValue As Long
End Namespace

Type SuppressedAlias As Long
Type SuppressedAlias As Long ' SUPPRESSED: FBL-DECL-030@SuppressedAlias; fblint: disable-line FBL-DECL-030; intentional repeated contract.
' end of test_declaration_repetitions.bas
