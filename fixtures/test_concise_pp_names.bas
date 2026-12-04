' Project: fb-linter concise preprocessing tests
' File: test_concise_pp_names.bas
' Purpose: Check ordinary and keyword member names in Defined operands.
' Responsibilities: Qualified member-query boundaries and trailing REM comments.
' This file intentionally does NOT instantiate or execute application objects.

Type QueryRecord
    As Integer Rem
End Type
Type ConstructorRecord
    As Integer Value
    Declare Constructor()
End Type
#If Defined(QueryRecord.Rem) ' EXPECT-CONCISE@2:#IfDef QueryRecord.Rem
#EndIf
#If Not Defined(QueryRecord.Rem) ' EXPECT-CONCISE@2:#IfNDef QueryRecord.Rem
#EndIf
#If Defined(ConstructorRecord.Constructor) ' EXPECT-CONCISE@2:#IfDef ConstructorRecord.Constructor
#EndIf
#If 0
    #If Defined(QueryRecord.Rem) ' EXPECT-CONCISE@6:#IfDef QueryRecord.Rem
    #EndIf
#EndIf
#If Defined(QueryRecord.Rem) Rem EXPECT-CONCISE@2:#IfDef QueryRecord.Rem; "comment without a closing quote
#EndIf

' end of test_concise_pp_names.bas
