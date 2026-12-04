' Project: fb-linter redundant preprocessing tests
' File: test_redundant_pp.bas
' Purpose: Specify repeated guards independently of the implementation.
' Responsibilities: Positive sites and mutation, identity and branch controls.
' This file intentionally does NOT execute its selected statements.

#Define PresentFlag 1
Const ConstantFlag = 1

#If 1
    #If 1 ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf
#If ConstantFlag = 1
    #If ConstantFlag = 1 ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf
#If PresentFlag = 1
    #If PresentFlag = 1 ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf

#Ifdef PresentFlag
    #Ifdef PresentFlag ' EXPECT-REDUNDANT@6:true
    #EndIf
    #Ifndef PresentFlag ' EXPECT-REDUNDANT@6:false
    #EndIf
#EndIf
#Ifndef MissingFlag
    #Ifndef MissingFlag ' EXPECT-REDUNDANT@6:true
    #EndIf
    #Ifdef MissingFlag ' EXPECT-REDUNDANT@6:false
    #EndIf
#EndIf

' Active and skipped mutations must not be mistaken for repeated lookups.
#Ifdef PresentFlag
    #Undef PresentFlag
    #Ifndef PresentFlag
    #EndIf
#EndIf
#Define PresentFlag 1
#Ifdef PresentFlag
    #If 0
        #Undef PresentFlag
    #EndIf
    #Ifdef PresentFlag
    #EndIf
#EndIf
#Ifdef PresentFlag
    Print 1
    #Ifdef PresentFlag ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf
#Ifdef PresentFlag
    #Define UnrelatedFlag 1
    #Ifdef PresentFlag
    #EndIf
#EndIf
#Ifndef NewConstant
    Const NewConstant = 1
    #Ifndef NewConstant
    #EndIf
#EndIf
#Ifdef ConstantFlag
    #Ifdef ConstantFlag ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf

' The original opener is not the selected ancestor beneath an Else.
#If 0
    #If 0
    #EndIf
#Else
    #If 0
    #EndIf
#EndIf
#Ifdef PresentFlag
    #If 0
    #ElseIf 1
        #Ifdef PresentFlag
        #EndIf
    #EndIf
#EndIf
#If 0
#ElseIf 1
    #If 1 ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf

#If (1 + _
    2) = 3
    #If (1 + _ ' EXPECT-REDUNDANT@6:true
        2) = 3
    #EndIf
#EndIf
#If 1 /' comment
    continuation without an underscore '/
    #If 1 ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf

' Equal folded truth is not equal original condition spelling.
#If "first" = "first"
    #If "other" = "other"
    #EndIf
    #If "First" = "First"
    #EndIf
    #If "first" = "first" ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf
#If Defined(PresentFlag)
    #If Defined(PresentFlag) ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf
#If True
    #If True ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf

' Missing macro endpoints and callback state do not acquire guessed proof.
#If PresentFlag
    #If PresentFlag
    #EndIf
#EndIf
#If __LINE__ > 0
    #If __LINE__ > 0
    #EndIf
#EndIf
#If 1
    #If 1 ' fblint: disable-line FBL-PP-006 -- test suppression; EXPECT-REDUNDANT-SUPPRESSED@6:true
    #EndIf
#EndIf

#If 1
#Line 400 "logical-redundant-input.bas"
    #If 1 ' EXPECT-REDUNDANT@6:true
    #EndIf
#EndIf
' end of test_redundant_pp.bas
