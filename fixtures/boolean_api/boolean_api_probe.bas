' Project: fb-linter Boolean API regression fixtures
' File: boolean_api_probe.bas
' Purpose: Exercise source formals and original positional Boolean expressions.
' Responsibilities: Calls, defaults, members, continuations and quiet controls.
' This file intentionally does NOT link or invoke the external declarations.
#lang "fb"
#include once "boolean_api_probe.bi"

Const NamedChoice As Boolean = True
#define MacroChoice False
#define InvokeChoice(value) LocalFlag(value)
#define BooleanSignature(proc_name, param_name) Sub proc_name(ByVal param_name As Boolean)

BooleanSignature(GeneratedFormal, generatedFlag) ' BOOLEAN:FBL-API-009:BooleanSignature:1
    Print generatedFlag
End Sub

Sub LocalFlag(ByVal flag As Boolean = ((True))) ' BOOLEAN:FBL-API-009:flag:1 BOOLEAN:FBL-API-010:flag:1 fblint: disable-line FBL-API-009 -- suppression is a product control.
    Print flag
End Sub
Sub IntegerFlag(ByVal flag As Long = False) ' BOOLEAN:FBL-API-010:flag:1
    Print flag
End Sub
Sub CompoundDefault(ByVal flag As Boolean = (True And False)) ' BOOLEAN:FBL-API-009:flag:1
    Print flag
End Sub
Sub NamedDefault(ByVal flag As Boolean = NamedChoice) ' BOOLEAN:FBL-API-009:flag:1
    Print flag
End Sub
Sub ByReference(ByRef flag As Boolean) ' BOOLEAN:FBL-API-009:flag:1
    Print flag
End Sub
Sub PairFlags(ByVal firstFlag As Boolean, ByVal secondFlag As Boolean) ' BOOLEAN:FBL-API-009:firstFlag:1 BOOLEAN:FBL-API-009:secondFlag:1
    Print firstFlag, secondFlag
End Sub
Sub PointerFlag(ByVal flag As Boolean Ptr)
    Print flag
End Sub
Sub ArrayFlag(flag() As Boolean)
    Print LBound(flag)
End Sub

Type FlagBase Extends Object
    Declare Virtual Sub SetFlag(ByVal flag As Boolean = True) ' BOOLEAN:FBL-API-009:flag:1 BOOLEAN:FBL-API-010:flag:1
End Type
Type FlagDerived Extends FlagBase
    Declare Sub SetFlag(ByVal flag As Boolean = False) Override
End Type
Type FlagOwner
    StoredFlag As Boolean
    Declare Constructor(ByVal flag As Boolean = True) ' BOOLEAN:FBL-API-009:flag:1 BOOLEAN:FBL-API-010:flag:1
    Declare Sub SetFlag(ByVal flag As Boolean) ' BOOLEAN:FBL-API-009:flag:1
    Declare Property Enabled(ByVal flag As Boolean)
End Type
Sub FlagBase.SetFlag(ByVal flag As Boolean) ' BOOLEAN:FBL-API-009:flag:1
    Print flag
End Sub
Sub FlagDerived.SetFlag(ByVal flag As Boolean)
    Print flag
End Sub
Constructor FlagOwner(ByVal flag As Boolean) ' BOOLEAN:FBL-API-009:flag:1
    Print flag
End Constructor
Sub FlagOwner.SetFlag(ByVal flag As Boolean) ' BOOLEAN:FBL-API-009:flag:1
    Print flag
End Sub
Property FlagOwner.Enabled(ByVal flag As Boolean)
    Print flag
End Property

Dim As Boolean runtimeFlag = False
Dim As Boolean flags(0 To 1)
LocalFlag(True) ' BOOLEAN:FBL-API-008:True:1
LocalFlag False ' BOOLEAN:FBL-API-008:False:1
LocalFlag((True)) ' BOOLEAN:FBL-API-008:True:1
LocalFlag( _
    False) ' BOOLEAN:FBL-API-008:False:1
LocalFlag(NamedChoice)
LocalFlag(MacroChoice) ' BOOLEAN-PENDING:FBL-API-008:MacroChoice:1 -- missing expanded binding receipt.
LocalFlag(True And False)
LocalFlag(runtimeFlag)
LocalFlag()
PairFlags( /' delimiter trivia '/ True, False) ' BOOLEAN:FBL-API-008:True:1 BOOLEAN:FBL-API-008:False:1
PairFlags(((True)), False) ' BOOLEAN:FBL-API-008:True:1 BOOLEAN:FBL-API-008:False:1
PairFlags((False And False), True) ' BOOLEAN:FBL-API-008:True:1
InvokeChoice(True) ' BOOLEAN-PENDING:FBL-API-008:InvokeChoice:1 -- missing expanded binding receipt.
IntegerFlag(True) ' BOOLEAN:FBL-API-008:True:1
ForeignInteger(False) ' BOOLEAN:FBL-API-008:False:1
HeaderOnly(True) ' BOOLEAN:FBL-API-008:True:1
UnnamedOnly(False) ' BOOLEAN:FBL-API-008:False:1
ForeignFlag(True) ' BOOLEAN:FBL-API-008:True:1
ForeignVariadic(1, True, False) ' BOOLEAN:FBL-API-008:True:1 BOOLEAN:FBL-API-008:False:1
ByReference(True) ' BOOLEAN:FBL-API-008:True:1
PointerFlag(0)
ArrayFlag(flags())
Dim As Sub(ByVal As Boolean) callback = @LocalFlag
callback(False) ' BOOLEAN:FBL-API-008:False:1
Dim As FlagOwner owner = FlagOwner(True) ' BOOLEAN:FBL-API-008:True:1
owner.SetFlag(False) ' BOOLEAN:FBL-API-008:False:1
owner.Enabled = True

' end of boolean_api_probe.bas
