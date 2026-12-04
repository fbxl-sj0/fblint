' Project: fb-linter regression fixtures
' -------------------------------------
'
' File: test_corefoundation_retain_release.bas
'
' Purpose:
'
'     Exercise semantic recognition of direct null arguments to imported
'     Core Foundation retain/release APIs.
'
' Responsibilities:
'
'     - mark direct null pointer arguments to CFRetain, CFRelease, and
'       CFMakeCollectable
'     - keep ordinary pointer arguments quiet
'
' This file intentionally does NOT contain:
'
'     - linked Core Foundation implementations
'     - path-sensitive null-flow examples

#lang "fb"

Extern "C"
    Declare Function CFRetain CDecl (ByVal objectValue As Any Ptr) As Any Ptr
    Declare Sub CFRelease CDecl (ByVal objectValue As Any Ptr)
    Declare Function CFMakeCollectable CDecl _
        (ByVal objectValue As Any Ptr) As Any Ptr
End Extern

Sub TestCoreFoundationNullArguments()
    Dim As Any Ptr objectValue

    objectValue = CFRetain(0) ' EXPECT: FBL-PTR-031
    CFRelease(0) ' EXPECT: FBL-PTR-031
    objectValue = CFMakeCollectable(0) ' EXPECT: FBL-PTR-031

    objectValue = CFRetain(objectValue)
    CFRelease(objectValue)
    objectValue = CFMakeCollectable(objectValue)
End Sub

TestCoreFoundationNullArguments()

' end of test_corefoundation_retain_release.bas
