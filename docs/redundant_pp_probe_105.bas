' Project: fb-linter preprocessing audit
' File: redundant_pp_probe_105.bas
' Purpose: Observe nested guard identity and changes to compile-time state.
' Responsibilities: Guard ancestry, macro lifetimes, symbol probes and branches.
' This file intentionally does NOT execute statements or define lint expectations.

#Define PresentFlag 1
Const ConstantFlag = 1
#If 1
    #If 1
    #EndIf
#EndIf
#If ConstantFlag = 1
    #If ConstantFlag = 1
    #EndIf
#EndIf
#If PresentFlag = 1
    #If PresentFlag = 1
    #EndIf
#EndIf
#Ifdef PresentFlag
    #Ifdef PresentFlag
    #EndIf
    #Ifndef PresentFlag
    #EndIf
#EndIf
#Ifndef MissingFlag
    #Ifndef MissingFlag
    #EndIf
    #Ifdef MissingFlag
    #EndIf
#EndIf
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
    #Ifdef PresentFlag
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
    #Ifdef ConstantFlag
    #EndIf
#EndIf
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
    #If 1
    #EndIf
#EndIf
#If (1 + _
    2) = 3
    #If (1 + _
        2) = 3
    #EndIf
#EndIf
#If 1 /' comment
    continuation without an underscore '/
    #If 1
    #EndIf
#EndIf
#If "first" = "first"
    #If "other" = "other"
    #EndIf
#EndIf
#If 1
#Line 400 "logical_redundant_input.bas"
    #If 1
    #EndIf
#EndIf

' end of redundant_pp_probe_105.bas
