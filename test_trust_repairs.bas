'
' Project: fb-linter trust repair fixtures
' -----------------------------------------
'
' File: test_trust_repairs.bas
'
' Purpose:
'     Ensure diagnostic meaning does not depend on fixture-shaped identifiers.
'
' Responsibilities:
'     - keep suspicious identifier spellings safe when their values are used
'     - prove ordinary unused locals still reach parser-backed analysis
'     - reject unproved API documentation and target Timer diagnoses
'
' This file intentionally does NOT contain:
'     - expected compiler errors or runtime fixture calls
'

#lang "fb"

' lint:disable FBL002 reason: marker belongs to another review tool

Sub ExpectArray(values() As Integer)
    If UBound(values) >= LBound(values) Then Print values(LBound(values))
End Sub

Public Sub PublicOperation(ByRef notWritten As Integer)
    Dim unusedLocal As Integer = notWritten
    Dim assignedNeverRead As Integer = unusedLocal
    Dim values(0 To 1) As Integer

    Print assignedNeverRead
    Print VarPtr(notWritten)
    ExpectArray(values())
End Sub

Sub ActualUnusedLocal()
    Dim subtotal As Integer = 42
End Sub

Function ElapsedSeconds(ByVal startedAt As Double) As Double
    Return Timer - startedAt
End Function

' end of test_trust_repairs.bas
