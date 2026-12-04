' Project: fb-linter native literal audit
' File: macro-origins.bas
' Purpose: Observe literal use and discarded macro arguments independently.
' Responsibilities: One complete compiler control.
' This file intentionally does NOT claim physical macro-literal coverage.
#define accent "café"
Print accent
#define identity(x) x
Print identity("café")
#define ignored(x) "plain"
Print ignored("café")
#define unused "café"
' end of macro-origins.bas