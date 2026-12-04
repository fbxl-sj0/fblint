' Project: fb-linter Select Case fixtures
' File: test_case_constants.bas
' Purpose: Check compiler-valued alternatives, nested scopes and string keys.
' Responsibilities: Positive duplicates, real overlaps, empty ranges and controls.
' This file intentionally does NOT run redundant or impossible branches.
#Lang "fb"
Const As Integer FirstValue = 2
Const As String SlashText = "/"
Dim As Integer SelectorValue
Dim As String SelectorText
Select Case SelectorValue
Case FirstValue
Case 1 + 1                          ' EXPECT: FBL-CASE-003@6
Case 0 To 4                         ' EXPECT: FBL-CASE-004@6
Case 3 To 7                         ' EXPECT: FBL-CASE-004@6
Case 20 To 25
Case 22                             ' EXPECT: FBL-CASE-006@6
Case 30, 31, 30                     ' EXPECT: FBL-CASE-003@14
    Select Case SelectorValue
    Case 1
    Case 1                          ' EXPECT: FBL-CASE-003@10
    End Select
Case 8
Case 8                              ' EXPECT: FBL-CASE-003@6
Case 50 To 49                       ' EXPECT: FBL-CASE-005@6
Case Is < -10
Case Is >= -10
Case Else                           ' EXPECT: FBL-CASE-006@1
End Select
Select Case SelectorText
Case "\"
Case SlashText
Case "Alpha"
Case "alpha"
Case "A" & "lpha"                    ' EXPECT: FBL-CASE-003@6
Case "Z" To "A"                      ' EXPECT: FBL-CASE-005@6
Case !"\x41"
Case "A"                            ' EXPECT: FBL-CASE-003@6
Case !"A\x00B"                       ' EXPECT: FBL-CASE-003@6
Case "Case : To , Is"
Case ""
Case Is > ""
Case Else                           ' EXPECT: FBL-CASE-006@1
End Select
Select Case _
    SelectorValue
Case FirstValue _
    + 3 To _
    7
Case 5                              ' EXPECT: FBL-CASE-006@6
End Select
Select Case SelectorValue : Case 90 : Case 90 : End Select ' EXPECT: FBL-CASE-003@44
' end of test_case_constants.bas
