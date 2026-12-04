' Project: fb-linter regression fixtures
' File: a/shared.bi
' Purpose: Distinguish same-named headers in different directories.
' Responsibilities: One namespace-scoped constant.
' This file intentionally does NOT alias b/shared.bi.
#Pragma Once
Namespace IncludeIdentityA
    Const SharedValue As Integer = 17
End Namespace
' end of a/shared.bi
