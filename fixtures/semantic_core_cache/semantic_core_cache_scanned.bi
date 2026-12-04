' Project: fb-linter semantic-core cache fixture
' File: semantic_core_cache_scanned.bi
' Purpose: Provide included dynamic String append sites for replay parity.
' Responsibilities: Exercise local bindings, variables, AST and expressions.
' This file intentionally does NOT configure or invoke the compilation root.

Dim Shared As String SemanticCoreCacheSharedText

Sub SemanticCoreCacheExercise()
    Dim As String LocalText

    For Index As Integer = 1 To 3
        LocalText += Chr(Index)
    Next Index

    For Index As Integer = 1 To 3
        SemanticCoreCacheSharedText += Chr(Index)
    Next Index
End Sub

' end of semantic_core_cache_scanned.bi
