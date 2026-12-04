' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_multiple_declarations.bas
'
' Purpose:
'
'     Verify the optional one-symbol-per-declaration style check using
'     compiler-resolved declaration bindings.
'
' Responsibilities:
'
'     - report compiler-resolved multi-symbol variable and Const statements
'     - ignore commas in array bounds and string literals
'     - ignore colon-separated statements and UDT fields
'
' This file intentionally does NOT contain:
'
'     - runtime test harness logic
'     - production application behavior

#lang "fb"

Type MultipleDeclarationFields
    As Integer leftField, rightField
End Type

Sub TestMultipleDeclarations()
    Dim As Integer firstValue, secondValue ' EXPECT: FBL-DECL-016
    Dim leftBound As Integer = 1, rightBound As Integer = 2 ' EXPECT: FBL104 EXPECT-SELECTED: FBL-DECL-016
    Const firstConstant As Integer = 3, secondConstant As Integer = 4 ' EXPECT: FBL-DECL-016
    Static firstStatic As Integer = 5, secondStatic As Integer = 6 ' EXPECT: FBL-DECL-016
    ' VAR is outside this policy's original storage-declaration scope.
    Var firstInferred = 7, secondInferred = 8

    Print firstValue, secondValue, leftBound, rightBound
    Print firstConstant, secondConstant, firstStatic, secondStatic
    Print firstInferred, secondInferred

    Dim matrix(0 To 1, 0 To 1) As Integer
    Dim commaText As String = "one, two"
    Dim firstSingle As Integer: Dim secondSingle As Integer
End Sub

Common commonLeft As Integer, commonRight As Integer ' EXPECT: FBL-DECL-016
Extern externalLeft As Integer, externalRight As Integer ' EXPECT: FBL-DECL-016

' end of test_multiple_declarations.bas
