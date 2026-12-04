' Project: fb-linter concise preprocessing tests
' File: test_concise_pp.bas
' Purpose: Independently specify original single-query policy sites.
' Responsibilities: Active, inactive, negated and compound condition controls.
' This file intentionally does NOT derive expectations from semantic output.

#Define BuildFlag 1
#Define Wrap(x) (x)
#Define Guard Defined(BuildFlag)
#If Defined(BuildFlag) ' EXPECT-CONCISE@2:#IfDef BuildFlag
#EndIf
  # If Not Defined(MissingFlag) ' EXPECT-CONCISE@5:#IfNDef MissingFlag
#EndIf
#If ((Defined(BuildFlag))) ' EXPECT-CONCISE@2:#IfDef BuildFlag
#EndIf
#If Not (Not (Defined(BuildFlag))) ' EXPECT-CONCISE@2:#IfDef BuildFlag
#EndIf
#If (Not Defined(BuildFlag)) ' EXPECT-CONCISE@2:#IfNDef BuildFlag
#EndIf
#If Not Not Not Defined(MissingFlag) ' EXPECT-CONCISE@2:#IfNDef MissingFlag
#EndIf
#If 0
#ElseIf Defined(BuildFlag) ' EXPECT-CONCISE@2:#ElseIfDef BuildFlag
#ElseIf Not Defined(AnotherMissing) ' EXPECT-CONCISE@2:#ElseIfNDef AnotherMissing
#EndIf
#If 1
#ElseIf Defined(BuildFlag) ' EXPECT-CONCISE@2:#ElseIfDef BuildFlag
#EndIf
#If 0
    #If Defined(BuildFlag) ' EXPECT-CONCISE@6:#IfDef BuildFlag
    #ElseIf Not Defined(MissingFlag) ' EXPECT-CONCISE@6:#ElseIfNDef MissingFlag
    #EndIf
    #If Defined(BuildFlag
    #EndIf
    #If (Not (Defined(BuildFlag))) ' EXPECT-CONCISE@6:#IfNDef BuildFlag
    #EndIf
#EndIf
#If /' nested /' comment '/ '/ Defined _ ' EXPECT-CONCISE@2:#IfDef BuildFlag
    (BuildFlag)
#EndIf
#If Defined( _ discarded + Defined(Other); EXPECT-CONCISE@2:#IfDef BuildFlag
    BuildFlag _ discarded extra )
    ) ' EXPECT-CONCISE-TAIL
#EndIf
' The original opening, rather than the closing line, owns this site.
#If Not /' EXPECT-CONCISE@2:#IfNDef MissingFlag
    names in block comments are prose
'/ Defined(MissingFlag)
#EndIf
#If Defined(BuildFlag) Rem EXPECT-CONCISE@2:#IfDef BuildFlag
#EndIf
#If Defined(__FB_LINUX__) ' EXPECT-CONCISE@2:#IfDef __FB_LINUX__
#EndIf

' None of these is the complete original single-query grammar.
#If Defined(BuildFlag) AndAlso Defined(MissingFlag)
#EndIf
#If Defined(BuildFlag) = 1
#EndIf
#If Not (Defined(BuildFlag) Or 0)
#EndIf
#If Wrap(Defined(BuildFlag))
#EndIf
#If Guard
#EndIf
#If "Defined(BuildFlag)"
#EndIf
#IfDef BuildFlag
#EndIf
#IfNDef MissingFlag
#EndIf
#If 0
#ElseIfDef BuildFlag
#ElseIfNDef MissingFlag
#EndIf

' end of test_concise_pp.bas
