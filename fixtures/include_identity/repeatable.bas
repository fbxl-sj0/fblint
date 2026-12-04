' Project: fb-linter regression fixtures
' File: repeatable.bas
' Purpose: Verify deliberate repeatable-header policy without automatic deletion.
' Responsibilities: Include the executable header twice.
' This file intentionally does NOT hide its repeated runtime behavior.
#Lang "fb"
#Include "repeatable.bi" ' FIRST: executable
#Include "repeatable.bi" ' EXPECT: FBL-INC-004 PRIOR: executable
' end of repeatable.bas
