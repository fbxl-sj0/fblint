' Project: fb-linter embedded NUL qualification
' File: embedded_nul.bas
' Purpose: Separate complete literal values from null-terminated string boundaries.
' Responsibilities: Actual selected string helpers, decoded values and quiet controls.
' This file intentionally does NOT execute the inspection procedures.
Sub Sink(ByRef Value As Const String)
    Dim As Long CountValue = Len(Value)
End Sub
#Define NulValue !"A\0B"
#Define NulAssign(OutputValue) OutputValue = !"A\0B"
#Define NestedAssign(OutputValue) NulAssign(OutputValue)
Sub InspectNul()
    Dim As String ResultValue, OtherValue = "prefix"
    ResultValue = !"A\0B" ' NUL: ResultValue
    ResultValue = *CPtr(ZString Ptr, StrPtr(!"A\0B")) ' NUL: ResultValue
    ResultValue += *CPtr(ZString Ptr, StrPtr(!"A\0B")) ' NUL: ResultValue
    ResultValue = OtherValue + *CPtr(ZString Ptr, StrPtr(!"A\0B")) ' NUL: ResultValue
    ResultValue = *CPtr(ZString Ptr, StrPtr(!"A\0B")) + OtherValue ' NUL: ResultValue
    Dim As Long CompareValue = (OtherValue = *CPtr(ZString Ptr, StrPtr(!"A\0B"))) ' NUL: Dim
    CompareValue = (*CPtr(ZString Ptr, StrPtr(!"A\0B")) <> OtherValue) ' NUL: CompareValue
    CompareValue = Len(*CPtr(ZString Ptr, StrPtr(!"A\0B")))
    ResultValue = WStr(!"A\0B") ' NUL: ResultValue
    ResultValue += WStr(!"A\0B") ' NUL: ResultValue
    Dim As WString * 16 WideValue = WStr(!"A\0B") ' NUL: Dim
    WideValue = WStr(!"A\0B") ' NUL: WideValue
    CompareValue = (WideValue = WStr(!"A\0B")) ' NUL: CompareValue
    ResultValue = !"A\0x12B" ' NUL: ResultValue
    ResultValue = !"A\0xFFB" ' NUL: ResultValue
    ResultValue = !"A\&h12B"
    ResultValue = !"A\0B" + OtherValue ' NUL: ResultValue
    ResultValue += !"A\0B" ' NUL: ResultValue
    CompareValue = (OtherValue = !"A\0B") ' NUL: CompareValue
    CompareValue = Len(!"A\0B")
    ResultValue = String(3, 0)
    ResultValue[0] = 65
    ResultValue[2] = 66
    Dim As String * 3 FixedValue = ResultValue
    OtherValue = FixedValue
    OtherValue = ResultValue
    OtherValue += ResultValue
    CompareValue = (OtherValue = ResultValue)
    Print !"A\0B"
    CompareValue = Len(!"A\0x12") ' NUL: CompareValue
    Const BufferBytes = !"A\0B"
    Dim As UString UtfValue = !"A\0B" ' NUL: Dim
    UtfValue += !"A\0B" ' NUL: UtfValue
    ResultValue = NulValue ' NUL: ResultValue
    NulAssign(ResultValue) ' NUL: NulAssign
    NestedAssign(ResultValue) ' NUL: NestedAssign
    Sink(OtherValue + !"A\0B") ' NUL: Sink
    WideValue += WStr(!"A\0B") ' NUL: WideValue
    WideValue = WStr(!"A\0B") + WideValue ' NUL: WideValue
End Sub
' end of embedded_nul.bas
