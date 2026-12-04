' Project: fb-linter regression fixtures
' File: test_nested_boolean_semantics.bas
' Purpose: Exercise compiler-owned direct nested Boolean blocks.
' Responsibilities: Stable bindings, accepted statements and distinct arms.
' This file intentionally does NOT execute its test procedures.
#lang "fb"

Dim Shared As Boolean SharedNestedFlag
#define nested_flag(value) value
#define nested_header If macroFlag Then

Sub GroupedBoolean()
    Dim As Boolean flag = True
    If (flag) Then
        If ((flag)) Then ' EXPECT: FBL-BOOL-022
            Print 1
        End If
    End If
End Sub

Sub ContinuedBoolean()
    Dim As Boolean flag = True
    If _
        flag Then
        If _
            flag Then ' EXPECT: FBL-BOOL-022
            Print 1
        End If
    End If
End Sub

Sub MacroBoolean()
    Dim As Boolean flag = True
    If nested_flag(flag) Then
        If nested_flag(flag) Then ' EXPECT: FBL-BOOL-022
            Print 1
        End If
    End If
End Sub

Sub MacroHeaderBoolean()
    Dim As Boolean macroFlag = True
    nested_header
        nested_header ' EXPECT: FBL-BOOL-022
            Print 1
        End If
    End If
End Sub

Sub LocalValueBoolean(ByVal flag As Boolean)
    If flag Then
        If flag Then ' EXPECT: FBL-BOOL-022
            Print 1
        End If
    End If
End Sub

Sub OtherReadsBoolean()
    Dim As Boolean flag = True
    Print flag
    If flag Then
        If flag Then ' EXPECT: FBL-BOOL-022
            Print 1
        End If
    End If
    Print flag
End Sub

Sub ConditionalCompilationBoolean()
    Dim As Boolean flag = True
    If flag Then
#if 1
        If flag Then ' EXPECT: FBL-BOOL-022
            Print 1
        End If
#endif
    End If
End Sub

Sub DistinctBindingsBoolean()
    Dim As Boolean firstFlag = True, secondFlag = True
    If firstFlag Then
        If secondFlag Then
            Print 1
        End If
    End If
End Sub

Sub ChangedBoolean()
    Dim As Boolean flag = True
    If flag Then
        flag = False
        If flag Then
            Print 1
        End If
    End If
End Sub

Sub InterveningDeclarationBoolean()
    Dim As Boolean flag = True
    If flag Then
        Dim As Boolean otherFlag = True
        If flag Then
            Print otherFlag
        End If
    End If
End Sub

Sub ReferenceBoolean(ByRef flag As Boolean)
    If flag Then
        If flag Then
            Print 1
        End If
    End If
End Sub

Sub SharedBoolean()
    If SharedNestedFlag Then
        If SharedNestedFlag Then
            Print 1
        End If
    End If
End Sub

Sub StaticBoolean()
    Static As Boolean flag = True
    If flag Then
        If flag Then
            Print 1
        End If
    End If
End Sub

Sub ElseBoolean()
    Dim As Boolean flag = True
    If flag Then
    Else
        If flag Then
            Print 1
        End If
    End If
End Sub

Sub InlineElseBoolean()
    Dim As Boolean flag = True
    If flag Then Else If flag Then Print 1
End Sub

Sub IndexedBoolean()
    Dim As Boolean flags(0 To 1)
    If flags(0) Then
        If flags(1) Then
            Print 1
        End If
    End If
End Sub

Sub NumericBoolean()
    Dim As Long flag = 1
    If flag Then
        If flag Then
            Print 1
        End If
    End If
End Sub

Sub LabelledBoolean()
    Dim As Boolean flag = True
    If flag Then
        labelInside:
        If flag Then
            Print 1
        End If
    End If
End Sub
' end of test_nested_boolean_semantics.bas
