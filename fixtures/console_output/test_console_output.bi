' Project: fb-linter console-output fixtures
' File: test_console_output.bi
' Purpose: Verify included physical sites and runtime/source identity separation.
' Responsibilities: Console output in an included body and alias lookalikes.
' This file intentionally does NOT define a filename-based test exemption.
Namespace Lookalike
    Declare Sub fb_PrintString CDecl Alias "fb_PrintString"(ByVal stream As Long, ByVal text As Any Ptr, ByVal mask As Long)
    Sub PrintText()
    End Sub
End Namespace
Sub includedOutput()
    Print "included" ' EXPECT-CONSOLE:Print
End Sub
' end of test_console_output.bi
