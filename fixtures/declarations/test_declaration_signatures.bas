' Project: FreeBASIC native signature diagnostics
' File: test_declaration_signatures.bas
' Purpose: Exercise the compiler's selected declaration contracts.
' Responsibilities: This case's named prototype and body checks.
' This file intentionally does NOT execute the declared procedures.
#lang "fb"
Declare Function Sample() As Long
Declare Function Sample( _
ByVal x As String _
) As String
' end of test_declaration_signatures.bas
