' Project: fb-linter compiler-source regression tests
' File: test_compiler_source_contexts.bas
' Purpose: Exercise keyword-shaped fields and query-local enum identities.
' Responsibilities: Keep real transfers distinct and assert enum type stability.
' This file intentionally does NOT run the assertions or install tools.
#lang "fb"

Type CompilerOptions
    gosub As Integer
    for As Integer
End Type

Sub CheckInput(ByVal input_value As Integer)
    Assert(input_value <> 0)
End Sub

' Anonymous enum members have source names, while the enum owner gets a
' compiler-generated name that must remain stable through assertion replay.
Enum
    ANONYMOUS_CONTINUE
    ANONYMOUS_RETURN
End Enum

Enum CompilerAction
    ACTION_CONTINUE
    ACTION_RETURN
End Enum

Function SelectAction(ByVal input_value As Integer) As CompilerAction
    If input_value Then Return ACTION_CONTINUE
    Return ACTION_RETURN
End Function

Sub RealTransfer()
    For loop_index As Integer = 0 To 1
    Next
    Goto finished
finished:
End Sub

' Fixed strings passed to mutable dynamic-string parameters require deferred
' copyback. These CALL-owned trees must participate in path validation.
Sub MutateText(ByRef text_value As String)
    text_value += "x"
End Sub

Sub FixedStringCopyback()
    Dim text_value As ZString * 32 = "input"
    MutateText(text_value)
End Sub

' end of test_compiler_source_contexts.bas
