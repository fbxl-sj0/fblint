' Project: fb-linter declaration regression
' File: test_declaration_types_fblite.bas
' Purpose: Exercise original implicit and suffix choices in a legacy dialect.
' Responsibilities: Accepted types, original formals and statement groups.
' This file intentionally does NOT reconstruct signatures in the test harness.
#Lang "fblite"
DefInt A-Z
Dim implicitValue ' EXPECT: FBL-DECL-021@implicitValue
Dim initializedImplicit = 2 ' EXPECT: FBL-DECL-021@initializedImplicit
Dim implicitLeft, explicitRight As Integer ' EXPECT: FBL-DECL-001@Dim FBL-DECL-021@implicitLeft ONLY16: FBL-DECL-016@Dim
Dim suffixValue%, typedValue As Integer ' EXPECT: FBL-DECL-002@suffixValue FBL-DECL-016@Dim
Dim suffixLeft%, suffixRight% ' EXPECT: FBL-DECL-002@suffixLeft FBL-DECL-002@suffixRight FBL-DECL-016@Dim
Dim legacyArray(0 To 1) ' EXPECT: FBL-DECL-021@legacyArray
Const LegacyInferred = (2 + 3) ' EXPECT: FBL-DECL-018@LegacyInferred
Const SuffixConstant% = 4
Const As Integer prefixConstant = 5
Declare Sub PrototypeNames(ByVal declarationValue As Integer, declarationText As Integer)
Sub PrototypeNames(ByVal bodyValue, bodyText) ' EXPECT: FBL-DECL-023@bodyValue FBL-DECL-023@bodyText
    Print bodyValue, bodyText
End Sub
Sub ArrayAndDefault(arrayArgument(), ByVal optionalValue = 1) ' EXPECT: FBL-DECL-023@arrayArgument FBL-DECL-023@optionalValue
    Print optionalValue, arrayArgument(0)
End Sub
Sub ContinuedFormals(ByVal continuedValue, _ ' EXPECT: FBL-DECL-023@continuedValue
    ByRef continuedOther) ' EXPECT: FBL-DECL-023@continuedOther
    Print continuedValue, continuedOther
End Sub
#Define LEGACY_SUB(n1, a1) Sub n1(ByVal a1)
LEGACY_SUB(MacroBody, MacroParameter) ' EXPECT: FBL-DECL-023@LEGACY_SUB
    Print MacroParameter
End Sub
#If 0
Sub GhostProcedure(ghostArgument)
End Sub
#EndIf
Print "legacy declaration types"
' end of test_declaration_types_fblite.bas
