' Project: fb-linter regression fixtures
' File: duplicates.bas
' Purpose: Prove duplicate and alternate-spelling include diagnostics.
' Responsibilities: Compiler identities, macro barriers and observable output.
' This file intentionally does NOT make a parent-relative path alone an error.
#Lang "fb"

#Include "leaf.bi" ' FIRST: plain
#Include "leaf.bi" ' EXPECT: FBL-INC-004 PRIOR: plain

#Define IncludeEpochA 1
#Include "leaf.bi" ' FIRST: aliases
#Include "./leaf.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: aliases
#Include "../include_identity/leaf.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: aliases
#Include Once "a/shared.bi" ' FIRST: shared
#Include Once "b/shared.bi"
#Include Once "./a/shared.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: shared

#Undef IncludeEpochA
#Include Once "leaf.bi" ' FIRST: once
Dim As Integer OrdinaryWork = IncludeIdentityValue
#Include Once "leaf.bi" ' EXPECT: FBL-INC-004 PRIOR: once
#Include Once _ ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: once
    $"../include_identity/leaf.bi"

#Define IncludeEpochB 1
#Include Once "space dir/spaced.bi" ' FIRST: spaced
#Include Once "space dir/./spaced.bi" ' EXPECT: FBL-INC-003,FBL-INC-004 PRIOR: spaced
#Include Once "included.bi"

#Define INCLUDE_MACRO_PATH "leaf.bi"
#Include Once INCLUDE_MACRO_PATH
#Include Once "leaf.bi" ' FIRST: aftermacro
#Include Once "leaf.bi" ' EXPECT: FBL-INC-004 PRIOR: aftermacro

#If 0
    #Include "./leaf.bi"
    #Include "../include_identity/leaf.bi"
#EndIf
#Include Once "leaf.bi"

#Ifdef __FB_LINUX__
    #Include Once "./leaf.bi"
    #Include Once "../include_identity/leaf.bi"
#Else
    #Include Once "leaf.bi"
    #Include Once "./leaf.bi"
#EndIf

/'
    #include "leaf.bi"
    #include "../include_identity/leaf.bi"
'/
Dim As String DirectiveExample = "#include ""leaf.bi"""
Print OrdinaryWork
' end of duplicates.bas
