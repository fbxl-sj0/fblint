' Project: fb-linter procedure declaration regression
' File: test_procedure_types_fblite.bas
' Purpose: Exercise original legacy result grammar independently of prototypes.
' Responsibilities: Default visibility, suffix/AS results and complete headers.
' This file intentionally does NOT execute the advisory examples.
#Lang "fblite"
DefInt A-Z
Option Private
Declare Function OriginalPrototype%(ByVal original_name As Integer)
Function OriginalPrototype(ByVal renamed_value As Integer) As Integer ' EXPECT: FBL-DECL-019@Function
    Return renamed_value
End Function
Declare Function TypedPrototype(ByVal original_name As Integer) As Integer
Function TypedPrototype(ByVal renamed_value As Integer) ' EXPECT: FBL-DECL-019@Function FBL-DECL-020@Function
    Return renamed_value
End Function
Function ImplicitResult() ' EXPECT: FBL-DECL-019@Function FBL-DECL-020@Function
    Function = 2
End Function
Public Function PublicImplicitResult() ' EXPECT: FBL-DECL-020@Public
    Return 3
End Function
Private Function PrivateImplicitResult() ' EXPECT: FBL-DECL-020@Private
    Return 4
End Function
Function SuffixResult%() ' EXPECT: FBL-DECL-019@Function
    Return 5
End Function
Function TypedResult() As Integer ' EXPECT: FBL-DECL-019@Function
    Return 6
End Function
Function ContinuedResult( _ ' EXPECT: FBL-DECL-019@Function FBL-DECL-020@Function
    ByVal value As Integer)
    Return value
End Function
#Define MakeLegacyFunction(proc_name) Function proc_name()
MakeLegacyFunction(MacroImplicitResult) ' EXPECT: FBL-DECL-019@MakeLegacyFunction FBL-DECL-020@MakeLegacyFunction
    Return 7
End Function
Function InlineResult(): Function = 8: End Function ' EXPECT: FBL-DECL-019@Function FBL-DECL-020@Function
#If 1
Function ActiveImplicitResult() ' EXPECT: FBL-DECL-019@Function FBL-DECL-020@Function
    Return 9
End Function
#EndIf
#If 0
Function InactiveResult()
End Function
#EndIf
' fblint: disable-next-line FBL-DECL-020
Private Function SuppressedImplicitResult()
    Return 10
End Function
' end of test_procedure_types_fblite.bas
