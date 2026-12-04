' Project: fb-linter configured source policy controls
' File: literal-argument-location.bas
' Purpose: Retain an explicit positive or quiet source-policy witness.
' Responsibilities: Accepted compiler syntax and intentional policy sites.
' This file intentionally does NOT execute the observed operations.
#lang "fb"

Namespace tempfile
 Sub NamedTemporaryFile(ByVal path_text As String)
 End Sub
End Namespace
tempfile.NamedTemporaryFile("/tmp")
' end of literal-argument-location.bas
