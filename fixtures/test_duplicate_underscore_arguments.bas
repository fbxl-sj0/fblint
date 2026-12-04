' Project: FBLint regression fixtures
' File: test_duplicate_underscore_arguments.bas
' Purpose:
'
'     Exercise compiler-confirmed procedure parameters whose names differ
'     only by a leading underscore.
'
' Responsibilities:
'
'     - report only the underscored parameter in a matching definition
'     - keep parameter lists, declarations, and separate procedures distinct
'
' This file intentionally does NOT contain:
'
'     - runtime behavior; the regression depends only on semantic facts
'
#lang "fb"

Declare Sub PrototypeOnly(ByVal item As Long, ByVal _item As Long) ' EXPECT: FBL-NAME-005

Sub MatchingPairs(ByVal value As Long, ByVal _value As Long, ByVal other As Long, ByVal _OTHER As Long) ' EXPECT: FBL-NAME-005 x2
    Print value, _value, other, _OTHER
End Sub

Sub MultilinePair( _
    ByVal state As Long, _
    ByVal _STATE As Long) ' EXPECT: FBL-NAME-005
    Print state, _STATE
End Sub

Sub ReversePair(ByVal _ready As Long, ByVal ready As Long) ' EXPECT: FBL-NAME-005
    Print _ready, ready
End Sub

Sub SeparateUnderscore(ByVal _count As Long)
    Print _count
End Sub

Sub SeparatePlain(ByVal count As Long)
    Print count
End Sub

Sub NotSameAfterLeadingUnderscore(ByVal data_value As Long, ByVal _dataValue As Long, ByVal __state As Long, ByVal _state As Long) ' EXPECT: FBL-NAME-005
    Print data_value, _dataValue, __state, _state
End Sub

Sub NestedCallbackIsNotAnOuterParameterPair( _
    ByVal callback As Sub(ByVal _inner As Long, ByVal inner As Long), _
    ByVal outer As Long, ByVal _outer As Long) ' EXPECT: FBL-NAME-005
    callback(1, 2)
    Print outer, _outer
End Sub

' end of test_duplicate_underscore_arguments.bas
