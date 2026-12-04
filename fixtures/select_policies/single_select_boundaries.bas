' Project: fb-linter single SELECT boundaries
' File: single_select_boundaries.bas
' Purpose: Cover native predicate, scope, exit and source-origin boundaries.
' Responsibilities: Independently marked advice and intentional quiet cases.
' This file intentionally does NOT execute its subject procedures.
#lang "fb"

Enum StateCode
    StateReady = 1
End Enum
Type RecordValue
    TextValue As String
End Type

Function ReadNumber(ByVal Value As Long) As Long
    Return Value
End Function
Function ReadText(ByRef Value As String) As String
    Return Value
End Function

Sub Predicates(ByVal Value As Long, ByVal BooleanValue As Boolean, ByVal Code As StateCode, _
    ByVal TextValue As String, ByVal WideValue As WString Ptr, ByRef Record As RecordValue)
    Select Case ReadNumber(Value) ' SINGLE: Select
    Case 1 + 1
        Print Value
    End Select
    Select Case BooleanValue ' SINGLE: Select
    Case True
        Print Value
    End Select
    Select Case Code ' SINGLE: Select
    Case StateReady
        Print Value
    End Select
    Select Case Value ' SINGLE: Select
    Case Is <> 1
        Print Value
    End Select
    Select Case Record.TextValue ' SINGLE: Select
    Case "ok"
        Print Value
    End Select
    Select Case *WideValue ' SINGLE: Select
    Case WStr("ok")
        Print Value
    End Select
    Select Case Value ' SINGLE: Select
    Case 1
        Print Value
    Case Else
    End Select
    Select Case Value
    Case 1
        Print Value
    Case Else
        ' Keep a documented fallback for a later implementation.
    End Select
    Select Case Value
    Case 1
        Print Value
    Case Else
        /' Keep this fallback documented. '/
    End Select
    Select Case Value
    Case 1
    End Select
    Select Case Value
    Case ReadNumber(Value)
        Print Value
    End Select
    Select Case ReadText(TextValue)
    Case "ok"
        Print Value
    End Select
    Select Case Value
    Case 1
        Print Value
    Case Else
        If Value < 0 Then Print Value
    End Select
    Select Case Value ' SINGLE: Select
    Case 1
        Dim As Long SavedValue = Value
        Print SavedValue
    Case Else
        Scope
            Print Value
        End Scope
        Print Value + 1
    End Select
End Sub

Sub ExitScopes(ByVal Value As Long)
    For IndexValue As Long = 0 To 2
        Select Case Value ' SINGLE: Select
        Case 1
            Exit For
        End Select
    Next IndexValue
    Select Case Value
    Case 1
        If Value > 0 Then Exit Select
    End Select
    Select Case Value ' SINGLE: Select
    Case 1
        Select Case Value
        Case 2
            Exit Select
        End Select
    End Select
End Sub
Sub QualifiedExits(ByVal Value As Long)
    Select Case Value
    Case 1
        Select Case Value
        Case 2
            Exit Select, Select
        End Select
    End Select
End Sub
Sub OpaqueCase(ByVal Value As Long)
    Select Case Value
    Case 1
        Asm
            nop
        End Asm
    End Select
End Sub

Sub SourceOrigins(ByVal Value As Long)
#define GENERATED_CASE 1
    Select Case Value
    Case GENERATED_CASE
        Print Value
    End Select
#define GENERATED_SELECTOR Value
    Select Case GENERATED_SELECTOR
    Case 1
        Print Value
    End Select
#define TWO_STATEMENTS Print Value : Print Value + 1
    Select Case Value
    Case 1
        Print Value
    Case Else
        TWO_STATEMENTS
    End Select
    Select Case Value: Case 1: Print Value: End Select ' SINGLE: Select
End Sub

' A temporary UDT receiver lives in the outer SELECT scope. Its scalar field
' must not hide that lifetime from the policy.
Type TrackedValue
    NumberValue As Long
    Declare Destructor()
End Type
Destructor TrackedValue()
    Print "tracked cleanup"
End Destructor
Function MakeTracked() As TrackedValue
    Dim As TrackedValue ResultValue
    ResultValue.NumberValue = 1
    Return ResultValue
End Function
Sub TemporaryReceiver()
    Select Case MakeTracked().NumberValue
    Case 1
        Print "selected"
    End Select
End Sub
Sub ScopedExit(ByVal Value As Long)
    Select Case Value
    Case 1
        Dim As TrackedValue LocalValue
        Exit Select
    End Select
End Sub
Sub PointerCase(ByVal Value As Long Ptr)
    Select Case Value ' SINGLE: Select
    Case 0
        Print "no value"
    End Select
End Sub

' end of single_select_boundaries.bas
