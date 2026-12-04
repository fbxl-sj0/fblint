' Project: FBLint include-cycle regression fixtures
' -------------------------------------------------
' File: include_once.bas
' Purpose: Verify that include-once does not hide a structural cycle.
#include once "include_once_a.bi"
Print 1
' end of include_once.bas
