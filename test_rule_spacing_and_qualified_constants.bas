/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_rule_spacing_and_qualified_constants.bas

    Purpose:

        Protect two parser boundaries that should not depend on source
        formatting or declaration visibility modifiers.

    Responsibilities:

        - keep an Err check valid across comments and blank lines
        - keep qualified Const declarations out of magic-number findings

    This file intentionally does NOT contain:

        - production file access
        - an unqualified executable magic number
'/ ' end of test fixture header

#lang "fb"

Private Const TEST_DOCUMENTED_MAXIMUM As Integer = 200

Sub CheckSpacedErrorPath()
    Dim As Integer fileNumber
    Dim As UByte value

    fileNumber = FreeFile
    If Open("fixture.bin" For Binary Access Read As #fileNumber) <> 0 Then
        Return
    End If

    Get #fileNumber, , value

    ' Comments and blank lines do not end the immediate Err-check window.
    If Err <> 0 Then
        Close #fileNumber
        Return
    End If

    Close #fileNumber
End Sub

Sub UseDocumentedConstant()
    Dim As Integer value
    value = TEST_DOCUMENTED_MAXIMUM
End Sub

' end of test_rule_spacing_and_qualified_constants.bas
