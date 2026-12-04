' Project: fb-linter concise preprocessing tests
' File: test_concise_pp_suffixes.bas
' Purpose: Check legacy suffixes and committed REM keyword removal.
' Responsibilities: Native name-query spellings without keyword guesses.
' This file intentionally does NOT run application code.

#Lang "fblite"
Dim Scalar%
Dim TextValue$
#If Defined(Scalar%) ' EXPECT-CONCISE@2:#IfDef Scalar%
#EndIf
#If Not Defined(TextValue$) ' EXPECT-CONCISE@2:#IfNDef TextValue$
#EndIf
Option NoKeyword Rem
Dim Rem As Integer
#If Defined(Rem) ' EXPECT-CONCISE@2:#IfDef Rem
#EndIf
#If 0
    #If Defined(Rem) Rem is not a comment after keyword removal
    #EndIf
#EndIf

' end of test_concise_pp_suffixes.bas
