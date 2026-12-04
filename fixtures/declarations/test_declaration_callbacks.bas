' Project: FreeBASIC native callback conventions
' File: generated callback convention case
' Purpose: Exercise original callback type grammar at native boundaries.
' Responsibilities: This case's explicit convention and ownership checks.
' This file intentionally does NOT call imported procedures.
#lang "fb"
Declare Sub SetCallback Alias "foreign_set"( _
ByVal cb As _
Function() As Long)
' end of generated callback convention case
