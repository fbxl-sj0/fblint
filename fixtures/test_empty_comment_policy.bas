' Project: fb-linter comment policy tests
' File: test_empty_comment_policy.bas
' Purpose: Exercise compiler-accepted empty comments and presentation groups.
' Responsibilities: Line markers, literals, blocks, macros and inactive text.
' This file intentionally does NOT contain a source-matching rule implementation.
#Lang "fb"
Dim As Integer Value

'
Rem
Value = 1 '
Value = 2: Rem
' Group introduction
'
' Group conclusion

    '
 ' Different indentation
 '

'
'

/' '/
/'
    '
    Rem
    /' '/
'/
Dim As String TextValue
TextValue = "' Rem"
TextValue = !"\"' Rem"
TextValue = $"\' Rem"
#Define SetValue Value = 3 '
SetValue
#Macro SetAgain()
    '
    Value = 4
#EndMacro
SetAgain()
#If 0
    '
    Rem
#EndIf
Value = 5 ' meaningful ' marker
Value = 6: Rem meaningful REM text
Value = 7 ''
Rem ' content is not empty
' end of test_empty_comment_policy.bas
