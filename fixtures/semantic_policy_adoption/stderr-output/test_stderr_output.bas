' Project: fb-linter direct standard-error output policy
' File: test_stderr_output.bas
' Purpose: Measure native standard-stream and selected output contracts.
' Responsibilities: CRT output, unrelated streams and source lookalikes.
' This file intentionally does NOT run any output operation.
#lang "fb"
#Include Once "crt/stdio.bi"

Sub ReviewOutput(ByVal other_stream As FILE Ptr)
    fprintf(stderr, "value=%d", 1)
    fputs("message", stderr)
    fputc(65, stderr)
    fwrite(StrPtr("x"), 1, 1, stderr)
    perror("operation")
    fprintf(stdout, "ordinary")
    fputs("file", other_stream)
    Print #2, "numbered file, not OS stderr"
End Sub

' end of test_stderr_output.bas
