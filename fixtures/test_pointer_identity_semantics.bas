' Project: fb-linter regression tests
' File: test_pointer_identity_semantics.bas
' Purpose: Exercise both built-in pointer identity directions.
' Responsibilities: Types, qualifiers, storage, effects and semantic boundaries.
' This file intentionally does NOT execute its pointer or callback examples.
#Lang "fb"
#Define ReadStorage(item) *(@item)
#Define PointerValue(item) @(*item)
Enum Choice
    choiceZero = 0
    choiceOne = 1
End Enum
Type RecordValue
    value As Long
    textValue As String
    pointerValue As Long Ptr
End Type
Union UnionValue
    value As Long
    otherValue As ULong
End Union
Type AddressOverride
    value As Long
    Declare Operator @() As Long Ptr
End Type
Declare Function IndexCall() As Long
Declare Function PointerCall() As Long Ptr
Declare Function StorageCall() ByRef As Long
Declare Sub TakeRef(ByRef value As Long)
Declare Sub TakePtr(ByRef value As Long Ptr)
Sub Places(ByRef parameter As Long, arrayParameter() As Long)
    Dim As Long n
    Dim As Boolean flag
    Dim As Choice e
    Dim As String s
    Dim As UString u
    Dim As ZString * 16 z
    Dim As WString * 16 w
    Dim As String * 16 fixedText
    Dim As RecordValue r
    Dim As UnionValue v
    Dim As Long Ptr p
    Dim As Long Ptr Ptr pp
    Dim As Const Long Ptr cp
    Dim As Long Const Ptr topConst = p
    Dim As Const Long cn = 3
    Dim As AddressOverride overloaded
    Dim fixedArray(0 To 9) As Long
    ReDim dynamicArray(0 To 9) As Long
    Dim pointerArray(0 To 9) As Long Ptr
    Dim As Long i
    Dim ByRef aliasValue As Long = n
    n = *(@n) ' EXPECT:FBL-PTR-031
    flag = *(@flag) ' EXPECT:FBL-PTR-031
    e = *(@e) ' EXPECT:FBL-PTR-031
    s = *(@s) ' EXPECT:FBL-PTR-031
    u = *(@u) ' EXPECT:FBL-PTR-031
    z = *(@z) ' EXPECT:FBL-PTR-031
    w = *(@w) ' EXPECT:FBL-PTR-031
    r = *(@r) ' EXPECT:FBL-PTR-031
    v = *(@v) ' EXPECT:FBL-PTR-031
    n = *(@r.value) ' EXPECT:FBL-PTR-031
    s = *(@r.textValue) ' EXPECT:FBL-PTR-031
    p = *(@r.pointerValue) ' EXPECT:FBL-PTR-031
    n = *(@fixedArray(i)) ' EXPECT:FBL-PTR-031
    n = *(@dynamicArray(i)) ' EXPECT:FBL-PTR-031
    n = *(@arrayParameter(i)) ' EXPECT:FBL-PTR-031
    n = *(@parameter) ' EXPECT:FBL-PTR-031
    n = *(@aliasValue) ' EXPECT:FBL-PTR-031
    n = *(@fixedArray(IndexCall())) ' EXPECT:FBL-PTR-031
    n = *(@(StorageCall())) ' EXPECT:FBL-PTR-031
    *(@n) = 2 ' EXPECT:FBL-PTR-031
    TakeRef(*(@n)) ' EXPECT:FBL-PTR-031
    n = *((((@n)))) ' EXPECT:FBL-PTR-031
    n = *VarPtr(n) ' EXPECT:FBL-PTR-031
    n = ReadStorage(n) ' EXPECT:FBL-PTR-031 SITE:9
    p = @(*p) ' EXPECT:FBL-PTR-039
    pp = @(*pp) ' EXPECT:FBL-PTR-039
    p = @(**pp) ' EXPECT:FBL-PTR-039
    p = @(*(*pp)) ' EXPECT:FBL-PTR-039
    p = @(*PointerCall()) ' EXPECT:FBL-PTR-039
    TakePtr(@(*p)) ' EXPECT:FBL-PTR-039
    p = @(*CPtr(Long Ptr, p)) ' EXPECT:FBL-PTR-039
    p = CPtr(Long Ptr, @(*p)) ' EXPECT:FBL-PTR-039
    p = @(*r.pointerValue) ' EXPECT:FBL-PTR-039
    p = @(*pointerArray(IndexCall())) ' EXPECT:FBL-PTR-039
    p = VarPtr(*p) ' EXPECT:FBL-PTR-039 SITE:5
    p = PointerValue(p) ' EXPECT:FBL-PTR-039 SITE:9
    p = @(((*p))) ' EXPECT:FBL-PTR-039
    cp = @(*cp) ' EXPECT:FBL-PTR-039
    n = *(@cn) ' EXPECT:FBL-PTR-031
    n = **(@p) ' EXPECT:FBL-PTR-031
    n = *p
    n = *(Cast(Long Ptr, @n))
    n = *(CPtr(Long Ptr, VarPtr(n)))
    n = *(@overloaded)
    fixedText = *(@fixedText) ' EXPECT:FBL-PTR-031
    p = @(*topConst)
    n = SizeOf(*(@n))
    n = Len(*(@s)) ' EXPECT:FBL-PTR-031
    n = SizeOf(@(*p))
    Dim As TypeOf(*(@n)) typedN
    Dim As TypeOf(@(*p)) typedP
#If 0
    n = *(@n)
    p = @(*p)
#EndIf
End Sub
Sub PointerLevels()
    Dim As Long n
    Dim As Long Ptr p1 = @n
    Dim As Long Ptr Ptr p2 = @p1
    Dim As Long Ptr Ptr Ptr p3 = @p2
    Dim As Long Ptr Ptr Ptr Ptr p4 = @p3
    Dim As Long Ptr Ptr Ptr Ptr Ptr p5 = @p4
    Dim As Long Ptr Ptr Ptr Ptr Ptr Ptr p6 = @p5
    Dim As Long Ptr Ptr Ptr Ptr Ptr Ptr Ptr p7 = @p6
    Dim As Long Ptr Ptr Ptr Ptr Ptr Ptr Ptr Ptr p8 = @p7
    n = ***(@p2) ' EXPECT:FBL-PTR-031
    n = ****(@p3) ' EXPECT:FBL-PTR-031
    n = *****(@p4) ' EXPECT:FBL-PTR-031
    n = ******(@p5) ' EXPECT:FBL-PTR-031
    n = *******(@p6) ' EXPECT:FBL-PTR-031
    n = ********(@p7) ' EXPECT:FBL-PTR-031
    n = *********(@p8) ' EXPECT:FBL-PTR-031
    p1 = @(**p2) ' EXPECT:FBL-PTR-039
    p1 = @(***p3) ' EXPECT:FBL-PTR-039
    p1 = @(****p4) ' EXPECT:FBL-PTR-039
    p1 = @(*****p5) ' EXPECT:FBL-PTR-039
    p1 = @(******p6) ' EXPECT:FBL-PTR-039
    p1 = @(*******p7) ' EXPECT:FBL-PTR-039
    p1 = @(********p8) ' EXPECT:FBL-PTR-039
End Sub
' end of test_pointer_identity_semantics.bas
