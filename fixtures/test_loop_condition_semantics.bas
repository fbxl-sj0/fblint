' Project: fb-linter regression tests
' File: test_loop_condition_semantics.bas
' Purpose: Exercise original predicates without source-header reconstruction.
' Responsibilities: Expansion, continuation, selected casts and hidden writes.
' This file intentionally does NOT execute potentially unbounded loops.
#lang "fb"
#define FLOAT_PREDICATE(value) ((value) < 2.5)
#define IMMUTABLE_LOOP(flag) While flag
#define CHANGE_FLAG(flag) flag = False
Type LoopBoolean As Boolean

Sub FloatingConditions()
    Dim As Double value
    Dim As Integer integerValue
    While FLOAT_PREDICATE(value) ' EXPECT: FBL-LOOP-016 EXPECT: FBL-LOOP-017
        Exit While
    Wend
    Do While _ ' EXPECT: FBL-LOOP-016 EXPECT: FBL-LOOP-017
        value > 2.0
        Exit Do
    Loop
    While value ' EXPECT: FBL-LOOP-016 EXPECT: FBL-LOOP-017
        Exit While
    Wend
    While CInt(value) < 5 ' EXPECT: FBL-LOOP-017
        Exit While
    Wend
    While SizeOf(value + 1.0) < 20
        Exit While
    Wend
    While integerValue < 5 ' EXPECT: FBL-LOOP-017
        value += 1.0
        Exit While
    Wend
End Sub

Sub ExpandedImmutableCondition()
    Dim As LoopBoolean flag = True
    IMMUTABLE_LOOP(flag) ' EXPECT: FBL-LOOP-017
        Print "body"
    Wend
End Sub

Sub GroupedImmutableCondition()
    Dim As Boolean flag = True
    Do
        Print "body"
    Loop Until (flag) ' EXPECT: FBL-LOOP-017
End Sub

Sub ExpandedWriteCondition()
    Dim As Boolean flag = True
    While flag
        CHANGE_FLAG(flag)
    Wend
End Sub

Sub EscapedCondition()
    Dim As Boolean flag = True
    Dim As Boolean Ptr escaped = @flag
    While flag
        *escaped = False
    Wend
End Sub

Sub ArrayCondition()
    Dim As Boolean flags(0 To 1)
    While flags(0)
        Exit While
    Wend
End Sub

Sub RepeatedCondition()
    Dim As Boolean flag = True
    While flag ' EXPECT: FBL-LOOP-017
        Exit While
    Wend
    Do While flag ' EXPECT: FBL-LOOP-017
        Exit Do
    Loop
End Sub

Sub ParameterCondition(ByVal flag As Boolean)
    While flag ' EXPECT: FBL-LOOP-017
        Exit While
    Wend
End Sub

Sub OpaqueCondition()
    Dim As Boolean flag = True
    While flag
        Asm
            nop
        End Asm
        Exit While
    Wend
End Sub
' end of test_loop_condition_semantics.bas
