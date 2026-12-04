' Project: fb-linter regression tests
' File: semantic_status_compiler.bas
' Purpose: Produce controlled compiler transport failures for the CI gate.
' Responsibilities: Copy an owned real export or emit deliberately bad data.
' This file intentionally does NOT parse FreeBASIC or replace the real compiler.
'
' Ownership: The runner supplies model/log paths inside its private directory.
' Every test-owned file handle is closed before exit. Arguments are inspected
' as data, never passed to a shell. Only the linter's requested model is written.
#Lang "fb"

Dim As String ModeText = Environ("FBLINT_STATUS_TEST_MODE")
Dim As String ModelPath
Dim As String ArgumentText
Dim As Integer ExpressionsOnly
Dim As Integer ArgumentIndex = 1
Do
    ArgumentText = Command(ArgumentIndex)
    If Len(ArgumentText) = 0 Then Exit Do
    If ArgumentText = "-semantic-model" OrElse _
       ArgumentText = "-semantic-model-expressions" Then
        ExpressionsOnly = (ArgumentText = "-semantic-model-expressions")
        ModelPath = Command(ArgumentIndex + 1)
        Exit Do
    End If
    ArgumentIndex += 1
Loop
If Len(ModelPath) = 0 Then End 2

Dim As String LogPath = Environ("FBLINT_STATUS_TEST_LOG")
Dim As Integer FileNumber = FreeFile
If Len(LogPath) <> 0 Then
    If Open(LogPath For Append As #FileNumber) <> 0 Then End 2
    Print #FileNumber, ModeText
    Close #FileNumber
End If

Select Case ModeText
Case "unsupported"
    Print "error 81: Invalid command-line option, '-semantic-model'"
    End 1
Case "missing"
    End 0
Case "precedence-failed"
    If ExpressionsOnly <> 0 Then End 1
End Select

If Open(ModelPath For Output As #FileNumber) <> 0 Then End 2
If (ModeText = "precedence-legacy-failed" OrElse ModeText = "precedence-legacy-invalid") AndAlso _
   ExpressionsOnly = 0 Then
    ' An empty, complete legacy transport keeps the reduced-model failure
    ' checks independent from schema 27, which needs no second invocation.
    Dim As Integer LegacyInput = FreeFile
    Dim As String LegacyPath = Environ("FBLINT_STATUS_TEST_MODEL")
    Dim As String LegacyLine, ModuleLine
    If Open(LegacyPath For Input As #LegacyInput) <> 0 Then Close #FileNumber: End 2
    Do While Eof(LegacyInput) = 0
        Line Input #LegacyInput, LegacyLine
        If Left(LegacyLine, 2) = "M" + Chr(9) Then ModuleLine = LegacyLine: Exit Do
    Loop
    Close #LegacyInput
    If Len(ModuleLine) = 0 Then Close #FileNumber: End 2
    Print #FileNumber, "FBCSEM"; Chr(9); "17"; Chr(9); "1.20.4"
    Print #FileNumber, ModuleLine
    Print #FileNumber, "END"; Chr(9); "17"; Chr(9); "1"; _
        Chr(9); "0"; Chr(9); "0"; Chr(9); "0"; Chr(9); "0"; _
        Chr(9); "0"; Chr(9); "0"; Chr(9); "0"; Chr(9); "0"; Chr(9); "1"
    Close #FileNumber
    End 0
End If
If ModeText = "precedence-legacy-failed" Then Close #FileNumber: End 1
If ModeText = "precedence-legacy-invalid" Then
    Print #FileNumber, "FBCSEM"; Chr(9); "17"; Chr(9); "1.20.4"
    Close #FileNumber
    End 0
End If
Select Case ModeText
Case "empty"
    ' An existing zero-byte output is not a successfully completed export.
Case "malformed", "precedence-invalid"
    If ModeText = "malformed" OrElse ExpressionsOnly <> 0 Then
        Print #FileNumber, "FBCSEM"; Chr(9); "20"; Chr(9); "1.20.4"
        Close #FileNumber
        End 0
    End If
Case "legacy"
    Print #FileNumber, "FBCSEM"; Chr(9); "2"; Chr(9); "1.20.4"
    Print #FileNumber, "M"; Chr(9); "test-root"
    Print #FileNumber, "END"; Chr(9); "2"; Chr(9); "1"; _
        Chr(9); "0"; Chr(9); "0"; Chr(9); "0"; Chr(9); "0"
    Close #FileNumber
    End 0
Case Else
    ' Other modes copy a genuine, independently generated supported export.
End Select

If ModeText <> "empty" Then
    Dim As Integer InputNumber = FreeFile
    Dim As String TemplatePath = Environ("FBLINT_STATUS_TEST_MODEL")
    If Open(TemplatePath For Input As #InputNumber) <> 0 Then
        Close #FileNumber
        End 2
    End If
    Dim As String LineText
    Do While Eof(InputNumber) = 0
        Line Input #InputNumber, LineText
        If ModeText = "unknown-producer" AndAlso Left(LineText, 7) = "FBCSEM" + Chr(9) Then
            Dim As Integer SchemaTab = InStr(8, LineText, Chr(9))
            If SchemaTab = 0 Then Close #InputNumber: Close #FileNumber: End 2
            LineText = Left(LineText, SchemaTab) + "9.9.9"
        End If
        Print #FileNumber, LineText
    Loop
    Close #InputNumber
End If
Close #FileNumber
If ModeText = "nonzero" Then End 1
End 0
' end of semantic_status_compiler.bas
