' Project: fb-linter native literal audit
' File: escape-fblite.bas
' Purpose: Observe native literal ownership and source boundaries.
' Responsibilities: One complete compile-only control.
' This file intentionally does NOT execute output or implement policy.
Option Escape
Print "escaped \"é\" quote"
Print $"raw é\"

' end of escape-fblite.bas
