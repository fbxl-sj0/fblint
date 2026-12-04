'
' Project: fb-linter style regression fixtures
' --------------------------------------------
'
' File: test_style_layout_safe.bas
'
' Purpose:
'
'     Exercise supported indentation forms and protected whitespace contexts.
'
' Responsibilities:
'
'     - cover both established Select Case indentation forms
'     - cover continuations, strings, comments, and preprocessor directives
'     - remain free of FBL015 through FBL019 diagnostics
'
' This file intentionally does NOT contain:
'
'     - unsafe whitespace examples
'     - production application behavior
'

#lang "fb"

#If Defined(__FB_WIN32__)
Const STYLE_PLATFORM_NAME As String = "windows,desktop"
#Else
Const STYLE_PLATFORM_NAME As String = "other,platform"
#EndIf

Type StyleHolder
    Private:
        Value_ As Integer

    Public:
        Declare Constructor()
End Type

Function StyleOptionalValue(ByVal FirstValue As Integer = 0, _
    ByVal MiddleValue As Integer = 0, _
    ByVal LastValue As Integer = 0) As Integer

    Function = FirstValue + MiddleValue + LastValue
End Function

Function StyleAddPair(ByVal LeftValue As Integer, _
    ByVal RightValue As Integer) As Integer

    Return LeftValue + RightValue
End Function

Sub StyleCompoundNext()
    Dim As Integer OuterIndex
    Dim As Integer InnerIndex

    For OuterIndex = 0 To 1
        For InnerIndex = 0 To 1
            Print OuterIndex; InnerIndex
        Next InnerIndex, OuterIndex
End Sub

Function StyleAlignedCase(ByVal Value As Integer) As String
    Select Case Value
    Case 1
        Return "one,item"
    Case Else: Return "other,item"
    End Select
End Function

Function StyleIndentedCase(ByVal Value As Integer) As String
    Select Case Value
        Case 1
            Return "one,item"
        Case Else
            Return "other,item"
    End Select
End Function

Dim As Integer StyleResult

StyleResult = StyleAddPair( _
    1, _
    2)
StyleResult += StyleOptionalValue(1, , 3)

/' Commas in this block comment, including 1,2 and 1 , 2, are not code. '/
Print StyleAlignedCase(StyleResult); StyleIndentedCase(StyleResult)
StyleCompoundNext

' end of test_style_layout_safe.bas
