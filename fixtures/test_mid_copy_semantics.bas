' Project: fb-linter regression tests
' File: test_mid_copy_semantics.bas
' Purpose: Exercise selected MID replacement counts and literal contracts.
' Responsibilities: Counted bytes, wide units, source identities and quiet controls.
' This file intentionally does NOT execute replacement fixtures.
Const ShortCount = 1 + 1
#Macro ReplaceText(target, text)
    Mid(target, 1, ShortCount) = text
#EndMacro
Sub ReviewReplacement(ByRef text As String, ByVal unknownCount As Integer, ByVal other As String)
    Mid(text, 1, 2) = "ABCD" ' EXPECT: FBL514
    Mid(text, 1, 7) = "ABCD" ' EXPECT: FBL514
    Mid(text, 1, ShortCount) = "ABCD" ' EXPECT: FBL514
    Mid(text, 1, 2) = !"A\0BC" ' EXPECT: FBL514
    Mid(text, 1, 3) = !"A\n" ' EXPECT: FBL514
    Mid(text, 1, 3) = WStr("ABCDE") ' EXPECT: FBL514
    Mid(text, -2, 2) = "ABCD" ' EXPECT: FBL513
    Mid(text, 1, 4) = "ABCD"
    Mid(text, 1, 4) = !"A\0BC"
    Mid(text, 1, 2) = !"A\n"
    Mid(text, 1, 1) = WStr(!"A\0BC")
    Mid(text, 1, 1) = Chr(65)
    Mid(text, 1, 1) = ""
    Mid(text, 1) = "ABCD"
    Mid(text, 1, -9) = "ABCD"
    Mid(text, 1, 0) = "ABCD"
    Mid(text, 0, 2) = "ABCD"
    Mid(text, -1, 0) = "ABCD" ' EXPECT: FBL513
    Mid(text, 1, unknownCount) = "ABCD"
    Mid(text, 1, 2) = other
    Mid(text, 1, Len(other)) = other
    ReplaceText(text, "ABCD") ' EXPECT: FBL514
    Dim wide As WString * 16
    Mid(wide, 1, 2) = WStr("ABCD") ' EXPECT: FBL514
    Mid(wide, 1, 7) = WStr("ABCD") ' EXPECT: FBL514
    Mid(wide, 1, 2) = WStr(!"\u03B1\u03B2\u03B3") ' EXPECT: FBL514
    Mid(wide, -1, 2) = WStr("ABCD") ' EXPECT: FBL513
    Mid(wide, 1, 4) = WStr("ABCD")
    Mid(wide, 1, 2) = WStr(!"\u03B1\u03B2")
    Mid(wide, 1, 1) = WStr(!"A\0BC")
    Mid(wide, 1, 0) = WStr("ABCD")
    Mid(wide, 1, -9) = WStr("ABCD")
    Mid(wide, 0, 2) = WStr("ABCD")
    If Mid(text, 1, 2) = _
        "ABCD" Then Print text
End Sub
Sub DeadReplacement(ByRef text As String)
    Return
    Mid(text, 1, 2) = "ABCD"
End Sub
#If 0
    Mid(undefined, 1, 2) = "ABCD"
#EndIf
' end of test_mid_copy_semantics.bas
