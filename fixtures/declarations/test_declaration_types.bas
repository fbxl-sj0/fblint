' Project: fb-linter declaration regression
' File: test_declaration_types.bas
' Purpose: Exercise native declaration statements without spelling heuristics.
' Responsibilities: Groups, macros, continuations, values and counterexamples.
' This file intentionally does NOT implement the rule or its test harness.
#Lang "fb"
#Include "test_declaration_types.bi"
Const InferredValue = (2 + 3) ' EXPECT: FBL-DECL-018@InferredValue
Const As Long typedLeft = 1, typedRight = 2 ' EXPECT: FBL-DECL-016@Const
Const ContinuedValue = _ ' EXPECT: FBL-DECL-018@ContinuedValue
    (3 + 4)
Const inferredLeft = 4, inferredRight = 5 ' EXPECT: FBL-DECL-016@Const FBL-DECL-018@inferredLeft FBL-DECL-018@inferredRight
Const colonValue = 7: Print colonValue ' EXPECT: FBL-DECL-018@colonValue
Dim As Long pairLeft, pairRight ' EXPECT: FBL-DECL-016@Dim
Dim initializedLeft As Long = 2, initializedRight As Long = 3 ' EXPECT: FBL104@Dim ONLY16: FBL-DECL-016@Dim
Dim zeroLeft As Long = (2 - 2), oneRight As Long = (4 - 3) ' EXPECT: FBL-DECL-016@Dim
Dim As Boolean flagLeft = True, flagRight = False ' EXPECT: FBL-DECL-016@Dim
Dim anyLeft As Long = Any, anyRight As Long = Any ' EXPECT: FBL-DECL-016@Dim
Dim pointerLeft As Long Ptr = 0, pointerRight As Long Ptr = 0 ' EXPECT: FBL-DECL-016@Dim
Dim arrayValue(0 To 1, 0 To 1) As Long
Dim commaText As String = "AS, Dim value = 99"
Dim As Long firstColonLeft, firstColonRight: Dim As Long lastColonLeft, lastColonRight ' EXPECT: FBL-DECL-016@Dim FBL-DECL-016@last:Dim
Dim As Long continuedLeft, _ ' EXPECT: FBL-DECL-016@Dim
    continuedRight
#Define DECLARE_PAIR(n1, n2) Dim As Long n1, n2
DECLARE_PAIR(macroLeft, macroRight) ' EXPECT: FBL-DECL-016@DECLARE_PAIR
#Define DECLARE_CONST(n1) Const n1 = (3 + 5)
DECLARE_CONST(MacroInferred) ' EXPECT: FBL-DECL-018@DECLARE_CONST
#If 0
Dim ghostLeft As Long = 2, ghostRight As Long = 3
Const GhostValue = 99
#EndIf
' FB-LINTER: DISABLE-NEXT-LINE FBL104
Dim suppressedLeft As Long = 2, suppressedRight As Long = 3
Dim unsignedLeft As ULongInt = &HFFFFFFFFFFFFFFFFULL, unsignedRight As ULongInt = &HFFFFFFFFFFFFFFFFULL ' EXPECT: FBL104@Dim ONLY16: FBL-DECL-016@Dim
Dim mixedAny As Long = Any, actualValue As Long = 2 ' EXPECT: FBL104@Dim ONLY16: FBL-DECL-016@Dim
Type RecordValue
    As Long leftField, rightField
    Const RecordConstant = 9 ' EXPECT: FBL-DECL-018@RecordConstant
End Type
Type SingleFieldRecord
    value As Long
End Type
Dim recordLeft As SingleFieldRecord = Type<SingleFieldRecord>(0), recordRight As SingleFieldRecord = Type<SingleFieldRecord>(1) ' EXPECT: FBL104@Dim ONLY16: FBL-DECL-016@Dim

Sub ExplicitFormals(ByVal scalarValue As Long, ByRef textValue As String)
    Print scalarValue, textValue
End Sub
Print "declaration types"
' end of test_declaration_types.bas
