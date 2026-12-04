' Project: fb-linter regression fixtures
' File: b/shared.bi
' Purpose: Distinguish same-named headers in different directories.
' Responsibilities: One independent namespace-scoped constant.
' This file intentionally does NOT alias a/shared.bi.
#Pragma Once
Namespace IncludeIdentityB
    Const SharedValue As Integer = 19
End Namespace
' end of b/shared.bi
