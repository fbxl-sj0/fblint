' Project: fb-linter regression fixtures
' -------------------------------------
'
' File: test_manual_string_repeat.bas
'
' Purpose:
'
'     Exercise the compiler-backed repeated-character string-loop check.
'
' Responsibilities:
'
'     - cover the exact fixed-count loop shape that can use String$
'     - keep conditional and otherwise effectful loops outside that subset
'
' This file intentionally does NOT contain:
'
'     - runtime test entry points
'     - automatic repair examples

#lang "fb"

Sub RepeatedConcatenation(ByRef resultText As String)
    For repeatIndex As Long = 1 To 8 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        resultText = resultText & "x" ' EXPECT: FBL-STR-015
    Next repeatIndex
End Sub

Sub RepeatedCompoundAppend(ByRef outputText As String)
    For fillIndex As Long = 1 To 4 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        outputText &= "!" ' EXPECT: FBL-STR-015
    Next fillIndex
End Sub

Sub MultipleCharacterCompoundAppend(ByRef textValue As String)
    For compoundPairIndex As Long = 1 To 8 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        textValue &= "xy" ' EXPECT: FBL-STR-008
    Next compoundPairIndex
End Sub

Sub ConditionalAppend(ByRef textValue As String)
    For conditionalIndex As Long = 1 To 8
        If conditionalIndex Mod 2 = 0 Then
            textValue = textValue & "c" ' EXPECT: FBL-STR-008
        End If
    Next conditionalIndex
End Sub

Sub EffectfulAppend(ByRef textValue As String, ByRef callCount As Long)
    For effectIndex As Long = 1 To 8 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        textValue = textValue & "d" ' EXPECT: FBL-STR-008
        callCount += 1
    Next effectIndex
End Sub

Sub MultipleCharacterAppend(ByRef textValue As String)
    For pairIndex As Long = 1 To 8 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        textValue = textValue & "xy" ' EXPECT: FBL-STR-008
    Next pairIndex
End Sub

Sub NonUnitStepAppend(ByRef textValue As String)
    For stepIndex As Long = 1 To 8 Step 2 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        textValue = textValue & "s" ' EXPECT: FBL-STR-008
    Next stepIndex
End Sub

Sub NonOneStartAppend(ByRef textValue As String)
    For startIndex As Long = 2 To 8 ' FB-LINTER: DISABLE-LINE FBL311 REASON: the counter is used only to control iterations.
        textValue = textValue & "n" ' EXPECT: FBL-STR-008
    Next startIndex
End Sub

Sub BuiltInFillExample(ByRef textValue As String)
    textValue &= String$(8, Asc("x"))
End Sub

' end of test_manual_string_repeat.bas
