' Project: fb-linter member-state regression fixtures
' File: virtual-defaults.bas
' Purpose: Preserve original defaults before virtual signature merging.
' Responsibilities: Virtual, abstract, override, unnamed, continued and callback formals.
' This file intentionally does NOT infer written defaults from canonical optional slots.
#Lang "fb"

Type BaseApi Extends Object
    Declare Virtual Sub Work(ByVal Amount As Long = 7) ' EXPECT: FBL-API-013@Amount
    Declare Abstract Sub AbstractWork(ByVal As Long = 8) ' EXPECT: FBL-API-013@ByVal
    Declare Virtual Sub BodyDefault(ByVal Amount As Long)
    Declare Virtual Sub NoRepeat(ByVal Amount As Long = 11) ' EXPECT: FBL-API-013@Amount
    Declare Virtual Sub Continued(ByVal Amount As Long _ ' EXPECT: FBL-API-013@Amount
        = 13)
    Declare Virtual Sub Descriptor(Values() As Long = Any)
    Declare Virtual Sub Callback(ByVal Handler As Sub(ByVal NestedValue As Long = 3))
    Declare Sub Ordinary(ByVal Amount As Long = 17)
End Type

Type DerivedApi Extends BaseApi
    Declare Sub Work(ByVal Amount As Long = 19) Override ' EXPECT: FBL-API-013@Amount
    Declare Sub NoRepeat(ByVal Amount As Long) Override
End Type

Sub BaseApi.BodyDefault(ByVal Amount As Long = 23) ' EXPECT: FBL-API-013@Amount
End Sub
Sub BaseApi.NoRepeat(ByVal Amount As Long)
End Sub

Dim CallbackPointer As Sub(ByVal NestedValue As Long = 29)

' end of virtual-defaults.bas
