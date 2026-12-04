' Project: fb-linter header import tests
' File: global_header_imports.bi
' Purpose: Distinguish accepted global and scoped imports in an included file.
' Responsibilities: Global, namespace, procedure and lexical-scope controls.
' This file intentionally does NOT infer privacy from an include guard.
#lang "fb"
#pragma once

Namespace HeaderSource
    Dim As Integer HeaderValue
End Namespace

Using HeaderSource
Using HeaderSource, HeaderSource

Namespace HeaderClient
    Using HeaderSource
End Namespace

Sub HeaderProcedure()
    Using HeaderSource
    Dim As Integer LocalValue = HeaderValue
End Sub

Scope
    Using HeaderSource
    Dim As Integer ScopedValue = HeaderValue
End Scope

' end of global_header_imports.bi
