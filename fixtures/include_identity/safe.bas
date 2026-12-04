' Project: fb-linter regression fixtures
' File: safe.bas
' Purpose: Reject duplicate claims without equivalent preprocessing state.
' Responsibilities: Macro bodies/calls, inactive branches and distinct files.
' This file intentionally does NOT give filename spelling semantic meaning.
#Lang "fb"

#Include Once "leaf.bi"
#Define IncludeChangingPolicy 1
#Include Once "leaf.bi"
#Undef IncludeChangingPolicy
#Include Once "./leaf.bi"
#If 0
    #Include "leaf.bi"
    #Include "../include_identity/leaf.bi"
#EndIf
#Include Once "leaf.bi"

#Macro ChangeIncludePolicy()
    #Define IncludeChangingPolicy 2
#EndMacro
ChangeIncludePolicy()
#Include Once "leaf.bi"

#Define HEADER_PATH "leaf.bi"
#Include Once HEADER_PATH
#Include Once "./leaf.bi"
#Include Once "a/shared.bi"
#Include Once "b/shared.bi"
Print IncludeIdentityValue
' end of safe.bas
