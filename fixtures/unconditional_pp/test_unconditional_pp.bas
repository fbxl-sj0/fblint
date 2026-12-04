' Project: fb-linter unconditional preprocessing tests
' File: test_unconditional_pp.bas
' Purpose: Specify independent original-source policy sites.
' Responsibilities: Literal guards and configured or skipped negative controls.
' This file intentionally does NOT compute its own expected diagnostics.

Const BuildChoice = 1
#Define BuildSwitch 1
#Define Wrapped(x) (x)
#If 0 ' EXPECT-PP@2
    #If 1
    #EndIf
#EndIf
#If 1 ' EXPECT-PP@2
#EndIf
  # If (2 + 3) * 4 = 20 ' EXPECT-PP@5
#EndIf
#If Not 0 AndAlso (8 Shr 2) = 2 ' EXPECT-PP@2
#EndIf
#If True ' EXPECT-PP@2
#EndIf
#If False ' EXPECT-PP@2
#EndIf
#If "BuildSwitch" ' EXPECT-PP@2
#EndIf
#If $"abc" = !"abc" ' EXPECT-PP@2
#EndIf
#If &H10 + &O10 + &B10 = 26 ' EXPECT-PP@2
#EndIf
#If 2 ^ 3 Mod 3 = 2 ' EXPECT-PP@2
#EndIf
#If .5D+1 >= 5.0F ' EXPECT-PP@2
#EndIf
#If /' nested /' comment '/ with BuildSwitch '/ 1 ' EXPECT-PP@2
#EndIf
#If 1 /' comment '/ + _ ' discarded BuildChoice; EXPECT-PP@2
    0
#EndIf
#If BuildChoice
#EndIf
#If BuildSwitch
#EndIf
#If Defined(BuildSwitch)
#EndIf
#If Defined(__FB_LINUX__)
#EndIf
#If Wrapped(1)
#EndIf
#If 1 OrElse BuildSwitch
#EndIf
#If 0 AndAlso BuildChoice
#EndIf
#If UnknownIdentifier
#EndIf
#If 0 ' EXPECT-PP@2
#ElseIf 1
#EndIf
#If 0 ' EXPECT-PP@2
    #If "invalid" = 1
    #EndIf
#EndIf

#If 1 ' EXPECT-PP@2
    Print BuildSwitch
#EndIf

' end of test_unconditional_pp.bas
