'
' Project: fb-linter regression fixtures
' --------------------------------------
'
' File: test_unused_local.bas
'
' Purpose:
'
'     Check unused-local diagnostics for variables with and without explicit
'     writes while preserving declarations whose object lifetime is observable.
'
' Responsibilities:
'
'     - cover compiler-confirmed scalar and string locals with no reads
'     - reject findings for values that are read, parameters, globals, and UDTs
'
' This file intentionally does NOT contain:
'
'     - runtime test output or unrelated expected diagnostics
'
#lang "fb"

Dim Shared As Integer finalizedCount

Type LifetimeOnly
    value As Integer
    Declare Constructor()
    Declare Destructor()
End Type

Constructor LifetimeOnly()
    finalizedCount += 1
End Constructor

Destructor LifetimeOnly()
    finalizedCount += 1
End Destructor

Sub UnusedUnassignedLocals()
    Dim neverWritten As Integer ' EXPECT: FBL311
    Dim explicitlyUninitialized As Integer = Any ' EXPECT: FBL311
    Dim unusedText As String ' EXPECT: FBL311
    Dim unusedFixedText As String * 8 ' EXPECT: FBL311
    Dim unusedPointer As Integer Ptr ' EXPECT: FBL311
    Dim unusedProcedure As Sub() ' EXPECT: FBL311
    Dim lifetimeObject As LifetimeOnly
End Sub

Sub ReadLocalIsSafe()
    Dim readValue As Integer = 1
    Print readValue
End Sub

Sub UnusedParameterIsDeferred(unusedArgument As Integer)
End Sub

' end of test_unused_local.bas
