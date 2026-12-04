' Project: fb-linter option-default audit
' File: option_base_probe.bas
' Purpose: Compare accepted Option Base values with actual array lower bounds.
' Responsibilities: Includes, macros, conditionals, colons and remapped sites.
' This file intentionally does NOT call non-zero indexing a correctness error.
#Lang "fblite"
#Include Once "option_base_probe.bi"
#Define OneDirective Option Base 1
#Define ValueTwo 2
#Macro TwoDirective
    Option Base 2
#EndMacro
OneDirective ' EXPECT-BASE:OneDirective
Dim OneValues(4) As Long
If LBound(OneValues) <> 1 Then End 1
Option Base ValueTwo ' EXPECT-BASE:Option
Dim TwoValues(4) As Long
If LBound(TwoValues) <> 2 Then End 2
TwoDirective ' EXPECT-BASE:TwoDirective
Option Base 1: Option Base 2 ' EXPECT-BASE:Option; EXPECT-BASE:Option
Dim ColonValues(4) As Long
If LBound(ColonValues) <> 2 Then End 3
#If 0
Option Base 4
#EndIf
#If 1
Option Base 3 ' EXPECT-BASE:Option
#EndIf
Dim ActiveValues(4) As Long
If LBound(ActiveValues) <> 3 Then End 4
#Line 500 "option-logical-name.bas"
Option Base 5 ' EXPECT-BASE:Option
Dim RemappedValues(6) As Long
If LBound(RemappedValues) <> 5 Then End 5
' The compiler accepts numeric literals and applies its existing CLng text
' conversion. Observe that committed value, not an invented float expression.
Option Base 1.5 ' EXPECT-BASE:Option
Dim FractionValues(4) As Long
Print "fraction="; LBound(FractionValues)
If LBound(FractionValues) <> CLng("1.5") Then End 6
Option Base 0.5
Dim ZeroValues(4) As Long
Print "half="; LBound(ZeroValues)
If LBound(ZeroValues) <> CLng("0.5") Then End 7
End 0
' end of option_base_probe.bas
