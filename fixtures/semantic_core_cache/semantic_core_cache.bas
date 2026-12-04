' Project: fb-linter semantic-core cache fixture
' File: semantic_core_cache.bas
' Purpose: Compile one root whose included file owns local semantic findings.
' Responsibilities: Establish the compilation unit and call the included code.
' This file intentionally does NOT contain the cache-owned warning sites.

#lang "fb"

#include once "semantic_core_cache_scanned.bi"

SemanticCoreCacheExercise()

' end of semantic_core_cache.bas
