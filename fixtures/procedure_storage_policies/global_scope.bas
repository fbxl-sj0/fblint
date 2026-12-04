' Project: fb-linter module storage scope fixtures
' File: global_scope.bas
' Purpose: Independently marked module-private storage with one use scope.
' Responsibilities: Real procedure, namespace, nested-scope and quiet cases.
' This file intentionally does NOT execute the subject procedures.
#lang "fb"

Dim Shared As Long SingleCounter ' CLOSER: SingleCounter
Dim Shared As Long TwoProcedures
Dim Shared As Long MainUse
Dim Shared As Long UnusedValue
Dim Shared As String PersistentText ' CLOSER: PersistentText
Dim Shared As Long TableValues(0 To 3) ' CLOSER: TableValues
Dim Shared As Long OtherStorage ' CLOSER: OtherStorage
Dim Shared As Long Ptr EscapedAddress ' CLOSER: EscapedAddress

Sub FirstProcedure()
    SingleCounter += 1
    SingleCounter += 2
    TwoProcedures += 1
    PersistentText = "state"
    TableValues(0) = 7
    Scope
        Scope
            TableValues(1) = TableValues(0)
        End Scope
    End Scope
End Sub

Sub SecondProcedure()
    TwoProcedures += 1
End Sub

Sub MainAndProcedure()
    MainUse += 1
End Sub
MainUse = 1

Sub SaveAddress()
    EscapedAddress = @OtherStorage
End Sub

Namespace Alpha
    Dim Shared As Long LocalState ' CLOSER: LocalState
    Sub UseState()
        LocalState = 9
    End Sub
End Namespace

Namespace Beta
    Dim Shared As Long LocalState
    Sub FirstUse()
        LocalState = 9
    End Sub
    Sub SecondUse()
        LocalState = 10
    End Sub
End Namespace

Dim Shared As Long MacroState ' CLOSER: MacroState
#Define TOUCH_STATE() MacroState += 1
Sub MacroUser()
    TOUCH_STATE()
End Sub

Public Dim Shared As Long PublicState
Sub PublicUser()
    PublicState = 9
End Sub

Type RecordValue
    Value As Long
End Type
Dim Shared As RecordValue RecordState ' CLOSER: RecordState
Sub RecordUser()
    With RecordState
        .Value = 7
    End With
End Sub

' end of global_scope.bas
