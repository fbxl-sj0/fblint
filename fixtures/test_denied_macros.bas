' Project: fb-linter configured macro tests
' File: test_denied_macros.bas
' Purpose: Exercise actual macro identities, histories and expansion phases.
' Responsibilities: Independent positive anchors and deliberate non-use controls.
' This file intentionally does NOT make fixture names into linter predicates.
#Include Once "denied_macros.bi"
#Include Once "denied_macros.bi"

#Define Forbidden 7
#Define WrapDenied() Forbidden
#Define TwiceDenied() (Forbidden + Forbidden)
#Define EmptyDenied
#Define StringifyDenied(value) #value
#Define JoinDenied(left_word,right_word) left_word##right_word
#Define CountWrapper(args...) __FB_ARG_COUNT__(args)
#Define ReplacedDenied 2
#Define SuffixDenied$ "text"
#Define NeedsCall(argument) (argument)
Namespace Container
    #Define ScopeDenied 3
End Namespace

Dim As Integer Total = Forbidden ' EXPECT-MACRO:Forbidden/FORBIDDEN
Total += WrapDenied() ' EXPECT-MACRO:WrapDenied/FORBIDDEN
Total += TwiceDenied() ' EXPECT-MACRO:TwiceDenied/FORBIDDEN
Total += ReplacedDenied ' EXPECT-MACRO:ReplacedDenied/REPLACEDDENIED
Total += ScopeDenied ' EXPECT-MACRO:ScopeDenied/SCOPEDENIED
EmptyDenied ' EXPECT-MACRO:EmptyDenied/EMPTYDENIED
Dim As String SavedText = StringifyDenied(Forbidden) ' EXPECT-MACRO:StringifyDenied/STRINGIFYDENIED EXPECT-MACRO:Forbidden/FORBIDDEN
SavedText = StringifyDenied(NeedsCall) ' EXPECT-MACRO:StringifyDenied/STRINGIFYDENIED
SavedText = SuffixDenied$ ' EXPECT-MACRO:SuffixDenied/SUFFIXDENIED
Dim JoinDenied(Joined,Number) As Integer ' EXPECT-MACRO:JoinDenied/JOINDENIED
JoinedNumber = CountWrapper(1,2,3) ' EXPECT-MACRO:CountWrapper/__FB_ARG_COUNT__
#If Forbidden = 7 ' EXPECT-MACRO:Forbidden/FORBIDDEN
    Total += MacroHeaderUse()
#EndIf
#If 0
    Total += Forbidden
    EmptyDenied
#EndIf

' Mere text does not establish an expansion or a use of NeverInvoked.
SavedText = "Forbidden EmptyDenied NeverInvoked"
' Forbidden
#Undef Forbidden
Scope
    Dim As Integer Forbidden = 3
    Total += Forbidden
End Scope
#Undef ReplacedDenied
#Define ReplacedDenied 5
Total += ReplacedDenied ' EXPECT-MACRO:ReplacedDenied/REPLACEDDENIED
' fblint: disable-next-line FBL-PP-004
Total += ReplacedDenied ' EXPECT-MACRO-SUPPRESSED:ReplacedDenied/REPLACEDDENIED
Dim As String UnicodePrefix = "tone: 𝄞": Total += ReplacedDenied ' EXPECT-MACRO:ReplacedDenied/REPLACEDDENIED
Total += __FB_EVAL__(ReplacedDenied + 1) ' EXPECT-MACRO:ReplacedDenied/REPLACEDDENIED
#Line 800 "macro-logical-file.bas"
Total += ReplacedDenied ' EXPECT-MACRO:ReplacedDenied/REPLACEDDENIED
' end of test_denied_macros.bas
