' Project: fb-linter direct standard-error output policy
' File: test_stderr_edges.bas
' Purpose: Exercise native wide, alias, generated and unrelated output forms.
' Responsibilities: Real selected contracts and independent negative controls.
' This file intentionally does NOT execute any CRT output.
#lang "fb"
#Include Once "crt/stdio.bi"

Namespace Renamed
    Extern "c"
        Declare Function EmitText Alias "fputs" (ByVal As Const ZString Ptr, ByVal As FILE Ptr) As Long
        Extern error_stream Alias "stderr" As FILE Ptr
    End Extern
End Namespace

Namespace Lookalike
    Dim Shared error_stream As FILE Ptr
    Function fputs(ByVal text_value As Const ZString Ptr, ByVal stream_value As FILE Ptr) As Long
        Return (text_value <> 0 AndAlso stream_value <> 0)
    End Function
End Namespace

Namespace Mangled
    Extern "c++"
        Extern error_stream Alias "stderr" As FILE Ptr
    End Extern
End Namespace

#Define ErrorMessage(text_value) fputs(text_value, stderr)
#Define NestedError(text_value) ErrorMessage(text_value)
Sub EdgeOutput(ByVal other_stream As FILE Ptr)
    Dim As WString * 5 wide_text = "wide"
    fwprintf(stderr, CPtr(Const wchar_t Ptr, @wide_text))
    fputwc(65, stderr)
    Renamed.EmitText("renamed API", stderr)
    NestedError("expanded")
    fputs("continuation", _
        stderr)
    fputs("group", (stderr))
    fputs("first", stderr): fputs("second", stderr)
    fputs("local lookalike", Lookalike.error_stream)
    Lookalike.fputs("not external", stderr)
    fputs("mangled stream", Mangled.error_stream)
    fputs("other", other_stream)
End Sub

' end of test_stderr_edges.bas
