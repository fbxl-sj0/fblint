''
'' Project: fb-linter regression fixtures
'' --------------------------------------
''
'' File: test_c_library_contract_buffers.bas
''
'' Purpose:
''
''     Exercise C library buffer-size and conditional-null contracts.
''
'' Responsibilities:
''
''     * expose compiler-owned fixed arrays, records and fixed strings
''     * verify offsets, products, minimum sizes and zero-length calls
''     * retain unknown dynamic-storage controls without invented capacities
''
'' This file intentionally does NOT contain:
''
''     * dynamic heap-size inference
''     * host runtime execution
''     * stream ownership expectations
''
#Lang "fb"

Type FourByteAddress
    Octets(0 To 3) As UByte
End Type

Type PacketBuffer
    Prefix As UByte
    Payload(0 To 3) As UByte
End Type

Extern "C"
    Declare Function ContractFread Alias "fread" ( _
        ByVal Buffer As Any Ptr, ByVal ItemSize As UInteger, _
        ByVal ItemCount As UInteger, ByVal Stream As Any Ptr) As UInteger
    Declare Function ContractFwrite Alias "fwrite" ( _
        ByVal Buffer As Any Ptr, ByVal ItemSize As UInteger, _
        ByVal ItemCount As UInteger, ByVal Stream As Any Ptr) As UInteger
    Declare Function ContractFgets Alias "fgets" ( _
        ByVal Buffer As UByte Ptr, ByVal BufferSize As Long, _
        ByVal Stream As Any Ptr) As ZString Ptr
    Declare Function ContractGetcwd Alias "getcwd" ( _
        ByVal Buffer As UByte Ptr, ByVal BufferSize As UInteger) As ZString Ptr
    Declare Function ContractReadlink Alias "readlink" ( _
        ByVal PathText As ZString Ptr, ByVal Buffer As UByte Ptr, _
        ByVal BufferSize As UInteger) As Integer
    Declare Function ContractBind Alias "bind" ( _
        ByVal SocketDescriptor As Long, ByVal AddressObject As Any Ptr, _
        ByVal AddressLength As ULong) As Long
    Declare Function ContractRecv Alias "recv" ( _
        ByVal SocketDescriptor As Long, ByVal Buffer As Any Ptr, _
        ByVal BufferSize As UInteger, ByVal Flags As Long) As Integer
    Declare Function ContractSetsockopt Alias "setsockopt" ( _
        ByVal SocketDescriptor As Long, ByVal Level As Long, _
        ByVal OptionName As Long, ByVal OptionValue As Any Ptr, _
        ByVal OptionLength As ULong) As Long
    Declare Function ContractGetnameinfo Alias "getnameinfo" ( _
        ByVal AddressObject As Any Ptr, ByVal AddressLength As ULong, _
        ByVal NodeText As UByte Ptr, ByVal NodeLength As ULong, _
        ByVal ServiceText As UByte Ptr, ByVal ServiceLength As ULong, _
        ByVal Flags As Long) As Long
    Declare Function ContractAsctimeR Alias "asctime_r" ( _
        ByVal TimeObject As Any Ptr, ByVal Buffer As ZString Ptr) As ZString Ptr
End Extern

Private Sub ExerciseBuffers(ByVal DynamicBuffer As Any Ptr, _
    ByVal DynamicSize As UInteger)
    Dim As UByte Bytes4(0 To 3)
    Dim As UByte Matrix2x3(0 To 1, 0 To 2)
    Dim As PacketBuffer Packet
    Dim As FourByteAddress AddressValue
    Dim As ZString * 8 FixedText
    Dim As Any Ptr StreamValue = CPtr(Any Ptr, 1)
    Dim As Any Ptr TimeValue = CPtr(Any Ptr, 1)
    Dim As UInteger SizeResult
    Dim As Integer NativeResult
    Dim As Long IntegerResult
    Dim As ZString Ptr TextResult

    SizeResult = ContractFread(@Bytes4(0), 2, 3, StreamValue) '' EXPECT[fread-product]: @Bytes4(0)
    SizeResult = ContractFwrite(@Bytes4(1), 1, 4, StreamValue) '' EXPECT[fwrite-offset]: @Bytes4(1)
    SizeResult = ContractFread(@Matrix2x3(1, 1), 1, 3, StreamValue) '' EXPECT[fread-matrix]: @Matrix2x3(1, 1)
    SizeResult = ContractFread(@Packet.Payload(2), 1, 3, StreamValue) '' EXPECT[fread-field]: @Packet.Payload(2)
    SizeResult = ContractFread(CPtr(Any Ptr, 0), 1, 1, StreamValue) '' EXPECT[fread-null]: CPtr(Any Ptr, 0)

    TextResult = ContractFgets(@Bytes4(0), 5, StreamValue) '' EXPECT[fgets-capacity]: @Bytes4(0)
    TextResult = ContractGetcwd(@Bytes4(0), 8) '' EXPECT[getcwd-capacity]: @Bytes4(0)
    NativeResult = ContractReadlink(StrPtr("entry"), @Bytes4(0), 5) '' EXPECT[readlink-capacity]: @Bytes4(0)
    NativeResult = ContractReadlink(StrPtr("entry"), CPtr(UByte Ptr, 0), 0) '' EXPECT[readlink-null]: CPtr(UByte Ptr, 0)

    IntegerResult = ContractBind(0, @AddressValue, 8) '' EXPECT[bind-capacity]: @AddressValue
    NativeResult = ContractRecv(0, @Bytes4(0), 5, 0) '' EXPECT[recv-capacity]: @Bytes4(0)
    IntegerResult = ContractSetsockopt(0, 0, 0, CPtr(Any Ptr, 0), 1) '' EXPECT[setsockopt-null]: CPtr(Any Ptr, 0)
    IntegerResult = ContractGetnameinfo(@AddressValue, 8, 0, 0, 0, 0, 0) '' EXPECT[getnameinfo-address]: @AddressValue
    IntegerResult = ContractGetnameinfo(@AddressValue, 4, @Bytes4(0), 5, 0, 0, 0) '' EXPECT[getnameinfo-node]: @Bytes4(0)
    IntegerResult = ContractGetnameinfo(@AddressValue, 4, 0, 0, _
        @Bytes4(0), 5, 0) '' EXPECT[getnameinfo-service]: @Bytes4(0)
    TextResult = ContractAsctimeR(TimeValue, @FixedText) '' EXPECT[asctime-capacity]: @FixedText

    '' Exact fits, zero-sized conditional buffers and dynamic capacity remain quiet.
    SizeResult = ContractFread(@Bytes4(0), 2, 2, StreamValue)
    SizeResult = ContractFread(CPtr(Any Ptr, 0), 0, 8, StreamValue)
    SizeResult = ContractFread(DynamicBuffer, 1, DynamicSize, StreamValue)
    TextResult = ContractFgets(@Bytes4(0), 4, StreamValue)
    TextResult = ContractGetcwd(CPtr(UByte Ptr, 0), 8)
    NativeResult = ContractRecv(0, CPtr(Any Ptr, 0), 0, 0)
    IntegerResult = ContractSetsockopt(0, 0, 0, CPtr(Any Ptr, 0), 0)
    IntegerResult = ContractGetnameinfo(@AddressValue, 4, 0, 0, 0, 0, 0)

    If TextResult <> 0 AndAlso NativeResult = &H7FFFFFFF AndAlso _
       IntegerResult = &H7FFFFFFF Then Print SizeResult
End Sub

ExerciseBuffers 0, 0

'' end of test_c_library_contract_buffers.bas
