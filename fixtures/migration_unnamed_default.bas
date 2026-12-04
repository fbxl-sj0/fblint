' Project: fb-linter migration regression
' File: migration_unnamed_default.bas
' Purpose: Exercise a macro-generated unnamed formal with a written default.
' Responsibilities: Keep the original declaration and unlocated-name control.
' This file intentionally does NOT call the declaration or supply its body.
#lang "fb"
#define define_routine Declare Sub Routine(ByVal As Integer = 7)
define_routine
' end of migration_unnamed_default.bas
