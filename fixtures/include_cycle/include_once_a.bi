' Project: FBLint include-cycle regression fixtures
' -------------------------------------------------
' File: include_once_a.bi
' Purpose: First include-once edge in a structural cycle.
#include once "include_once_b.bi"
' end of include_once_a.bi
