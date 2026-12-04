' Project: fb-linter redundant preprocessing audit
' File: redundant-pp-elseif-105-deprecated.bas
' Purpose: Check selected defined-name ElseIf branch identities.
' Responsibilities: Same and opposite guards in each native branch form.
' This file intentionally does NOT execute fixture bodies.
#lang "deprecated"
#Define PresentFlag 1
#If 0
#ElseIfdef PresentFlag
    #Ifdef PresentFlag ' EXPECT-RELATION@6:true
    #EndIf
    #Ifndef PresentFlag ' EXPECT-RELATION@6:false
    #EndIf
#EndIf
#If 0
#ElseIfndef MissingFlag
    #Ifndef MissingFlag ' EXPECT-RELATION@6:true
    #EndIf
    #Ifdef MissingFlag ' EXPECT-RELATION@6:false
    #EndIf
#EndIf
#Ifdef PresentFlag
    #If 0
    #ElseIfdef PresentFlag
        #Ifdef PresentFlag ' EXPECT-RELATION@10:true
        #EndIf
        #Ifndef PresentFlag ' EXPECT-RELATION@10:false
        #EndIf
    #EndIf
#EndIf
#Ifndef MissingFlag
    #If 0
    #ElseIfndef MissingFlag
        #Ifndef MissingFlag ' EXPECT-RELATION@10:true
        #EndIf
        #Ifdef MissingFlag ' EXPECT-RELATION@10:false
        #EndIf
    #EndIf
#EndIf
' end of redundant-pp-elseif-105-deprecated.bas
