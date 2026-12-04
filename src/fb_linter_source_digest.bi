' Project: fb-linter
' File: fb_linter_source_digest.bi
' Purpose: Match raw source bytes to an accepted compiler FILE revision.
' Responsibilities: Exact-byte SHA-256 with a portable fallback.
' This file intentionally does NOT open files, decode text or authenticate input.
'
' The compression arithmetic follows the compiler's semantic-source-file.bas
' implementation of FIPS 180-4. Keep words at 32 bits on both host targets;
' additions use 64 bits and explicit modulo reduction, not signed overflow.
' Targets: Native FreeBASIC host build; lint subjects use shared target options.
' Module API: Internal include surface for the linter build; not a standalone library interface.
' This file intentionally does NOT contain:
'     - the top-level program entry point, which is owned by fb_linter.bas.
#Ifndef FB_LINTER_SOURCE_DIGEST_BI
#Define FB_LINTER_SOURCE_DIGEST_BI

#Ifdef __FB_WIN32__
#Include Once "windows.bi"
#Include Once "win/wincrypt.bi"
#EndIf

Dim Shared As Const ULong SourceDigestRoundWords(0 To 63) = { _
    &h428a2f98UL, &h71374491UL, &hb5c0fbcfUL, &he9b5dba5UL, &h3956c25bUL, &h59f111f1UL, &h923f82a4UL, &hab1c5ed5UL, _
    &hd807aa98UL, &h12835b01UL, &h243185beUL, &h550c7dc3UL, &h72be5d74UL, &h80deb1feUL, &h9bdc06a7UL, &hc19bf174UL, _
    &he49b69c1UL, &hefbe4786UL, &h0fc19dc6UL, &h240ca1ccUL, &h2de92c6fUL, &h4a7484aaUL, &h5cb0a9dcUL, &h76f988daUL, _
    &h983e5152UL, &ha831c66dUL, &hb00327c8UL, &hbf597fc7UL, &hc6e00bf3UL, &hd5a79147UL, &h06ca6351UL, &h14292967UL, _
    &h27b70a85UL, &h2e1b2138UL, &h4d2c6dfcUL, &h53380d13UL, &h650a7354UL, &h766a0abbUL, &h81c2c92eUL, &h92722c85UL, _
    &ha2bfe8a1UL, &ha81a664bUL, &hc24b8b70UL, &hc76c51a3UL, &hd192e819UL, &hd6990624UL, &hf40e3585UL, &h106aa070UL, _
    &h19a4c116UL, &h1e376c08UL, &h2748774cUL, &h34b0bcb5UL, &h391c0cb3UL, &h4ed8aa4aUL, &h5b9cca4fUL, &h682e6ff3UL, _
    &h748f82eeUL, &h78a5636fUL, &h84c87814UL, &h8cc70208UL, &h90befffaUL, &ha4506cebUL, &hbef9a3f7UL, &hc67178f2UL }

Function SourceDigestRotate(ByVal Value As ULong, ByVal Bits As UInteger) As ULong
    Return (Value Shr Bits) Or (Value Shl (32 - Bits))
End Function

Sub SourceDigestBlock(Words() As ULong, Bytes() As UByte)
    Dim As ULong Schedule(0 To 63)
    For Index As Integer = 0 To 15
        Schedule(Index) = (CULng(Bytes(Index * 4)) Shl 24) Or (CULng(Bytes(Index * 4 + 1)) Shl 16) Or _
            (CULng(Bytes(Index * 4 + 2)) Shl 8) Or CULng(Bytes(Index * 4 + 3))
    Next Index
    For Index As Integer = 16 To 63
        Dim As ULong FirstWord = Schedule(Index - 15)
        Dim As ULong SecondWord = Schedule(Index - 2)
        Dim As ULong Sigma0 = SourceDigestRotate(FirstWord, 7) Xor SourceDigestRotate(FirstWord, 18) Xor (FirstWord Shr 3)
        Dim As ULong Sigma1 = SourceDigestRotate(SecondWord, 17) Xor SourceDigestRotate(SecondWord, 19) Xor (SecondWord Shr 10)
        Schedule(Index) = CULng((CULngInt(Schedule(Index - 16)) + Sigma0 + Schedule(Index - 7) + Sigma1) And &hffffffffULL)
    Next Index
    Dim As ULong A = Words(0)
    Dim As ULong B = Words(1)
    Dim As ULong C = Words(2)
    Dim As ULong D = Words(3)
    Dim As ULong E = Words(4)
    Dim As ULong F = Words(5)
    Dim As ULong G = Words(6)
    Dim As ULong H = Words(7)
    For Index As Integer = 0 To 63
        Dim As ULong Sigma1 = SourceDigestRotate(E, 6) Xor SourceDigestRotate(E, 11) Xor SourceDigestRotate(E, 25)
        Dim As ULong ChooseWord = (E And F) Xor ((Not E) And G)
        Dim As ULong FirstWord = CULng((CULngInt(H) + Sigma1 + ChooseWord + SourceDigestRoundWords(Index) + Schedule(Index)) And &hffffffffULL)
        Dim As ULong Sigma0 = SourceDigestRotate(A, 2) Xor SourceDigestRotate(A, 13) Xor SourceDigestRotate(A, 22)
        Dim As ULong Majority = (A And B) Xor (A And C) Xor (B And C)
        Dim As ULong SecondWord = CULng((CULngInt(Sigma0) + Majority) And &hffffffffULL)
        H = G: G = F: F = E
        E = CULng((CULngInt(D) + FirstWord) And &hffffffffULL)
        D = C: C = B: B = A
        A = CULng((CULngInt(FirstWord) + SecondWord) And &hffffffffULL)
    Next Index
    Dim As ULong State(0 To 7) = { A, B, C, D, E, F, G, H }
    For Index As Integer = 0 To 7
        Words(Index) = CULng((CULngInt(Words(Index)) + State(Index)) And &hffffffffULL)
    Next Index
End Sub

Type SourceDigestStream
    Words(0 To 7) As ULong
    Bytes(0 To 63) As UByte
    Used As Integer
    TotalBytes As ULongInt
End Type

Sub SourceDigestStart(ByRef State As SourceDigestStream)
    Dim As ULong InitialWords(0 To 7) = { _
        &h6a09e667UL, &hbb67ae85UL, &h3c6ef372UL, &ha54ff53aUL, _
        &h510e527fUL, &h9b05688cUL, &h1f83d9abUL, &h5be0cd19UL }
    For Index As Integer = 0 To 7
        State.Words(Index) = InitialWords(Index)
    Next
    State.Used = 0
    State.TotalBytes = 0
End Sub

Function SourceDigestUpdate(ByRef State As SourceDigestStream, ByVal DataBytes As Const UByte Ptr, _
    ByVal ByteCount As ULongInt) As Integer
    ' SHA-256's final length is a 64-bit bit count. Reject overflow before
    ' consuming any input; stream state belongs exclusively to one caller.
    If ByteCount > (&hffffffffffffffffULL Shr 3) - State.TotalBytes Then Return 0
    If ByteCount > 0 AndAlso DataBytes = 0 Then Return 0
    State.TotalBytes += ByteCount
    While ByteCount > 0
        State.Bytes(State.Used) = *DataBytes
        State.Used += 1
        DataBytes += 1
        ByteCount -= 1
        If State.Used = 64 Then
            SourceDigestBlock State.Words(), State.Bytes()
            State.Used = 0
        End If
    Wend
    Return -1
End Function

Function SourceDigestFinish(ByRef State As SourceDigestStream) As String
    Dim As ULongInt BitCount = State.TotalBytes * 8
    State.Bytes(State.Used) = &h80
    State.Used += 1
    If State.Used > 56 Then
        For Index As Integer = State.Used To 63
            State.Bytes(Index) = 0
        Next
        SourceDigestBlock State.Words(), State.Bytes()
        State.Used = 0
    End If
    For Index As Integer = State.Used To 55
        State.Bytes(Index) = 0
    Next
    For Index As Integer = 0 To 7
        State.Bytes(63 - Index) = CUByte((BitCount Shr (Index * 8)) And &hffULL)
    Next
    SourceDigestBlock State.Words(), State.Bytes()
    Dim As String ResultText
    For Index As Integer = 0 To 7
        ResultText += LCase(Hex(State.Words(Index), 8))
    Next
    Return ResultText
End Function

Function SourceRevisionDigestPortable(ByRef RawText As String) As String
    Dim As ULong Words(0 To 7) = { _
        &h6a09e667UL, &hbb67ae85UL, &h3c6ef372UL, &ha54ff53aUL, _
        &h510e527fUL, &h9b05688cUL, &h1f83d9abUL, &h5be0cd19UL }
    Dim As UByte Bytes(0 To 63)
    ' FB strings are bounded by signed 32-bit length; widening before padding
    ' leaves room for the marker and 64-bit bit count without size overflow.
    Dim As ULongInt TextBytes = CULngInt(Len(RawText))
    Dim As ULongInt PaddedBytes = ((TextBytes + 9 + 63) \ 64) * 64
    Dim As ULongInt BitCount = TextBytes * 8
    For Offset As ULongInt = 0 To PaddedBytes - 1 Step 64
        For Index As Integer = 0 To 63
            Dim As ULongInt Position = Offset + Index
            If Position < TextBytes Then
                Bytes(Index) = Asc(RawText, CLngInt(Position + 1))
            ElseIf Position = TextBytes Then
                Bytes(Index) = &h80
            ElseIf Position >= PaddedBytes - 8 Then
                Bytes(Index) = CUByte((BitCount Shr ((PaddedBytes - Position - 1) * 8)) And &hffULL)
            Else
                Bytes(Index) = 0
            End If
        Next Index
        SourceDigestBlock Words(), Bytes()
    Next Offset
    Dim As String DigestText = ""
    For Index As Integer = 0 To 7
        DigestText += LCase(Hex(Words(Index), 8))
    Next Index
    Return DigestText
End Function

#Ifdef __FB_WIN32__
Private Function SourceRevisionDigestWindows(ByRef RawText As String) As String
    ' Use the provider already required by context revision verification.
    ' The byte count excludes the terminator and includes embedded NULs.
    ' Handles are local to this call, so concurrent source workers share no
    ' provider state. Any API failure falls back to the portable compression.
    Const DIGEST_BYTES As DWORD = 32 ' SHA-256 is a 256-bit digest.
    Dim As HCRYPTPROV Provider
    Dim As HCRYPTHASH HashHandle
    Dim As DWORD HashSize, SizeBytes = Sizeof(HashSize), DigestSize = DIGEST_BYTES
    Dim As UByte Digest(0 To DIGEST_BYTES - 1)
    Dim As String ResultText
    ' CryptHashData has a 32-bit byte count; never truncate a larger input.
    If CULngInt(Len(RawText)) > &hffffffffULL Then Return ""
    If CryptAcquireContextA(@Provider, Null, Null, PROV_RSA_AES, CRYPT_VERIFYCONTEXT) = 0 Then Return ""
    If CryptCreateHash(Provider, CALG_SHA_256, 0, 0, @HashHandle) <> 0 Then
        If CryptHashData(HashHandle, Cast(Const UByte Ptr, StrPtr(RawText)), CULng(Len(RawText)), 0) <> 0 AndAlso _
           CryptGetHashParam(HashHandle, HP_HASHSIZE, Cast(UByte Ptr, @HashSize), @SizeBytes, 0) <> 0 AndAlso _
           SizeBytes = Sizeof(HashSize) AndAlso HashSize = DIGEST_BYTES Then
            If CryptGetHashParam(HashHandle, HP_HASHVAL, @Digest(0), @DigestSize, 0) <> 0 AndAlso _
               DigestSize = DIGEST_BYTES Then
                For Index As Integer = 0 To DIGEST_BYTES - 1
                    ResultText += LCase(Hex(Digest(Index), 2))
                Next Index
            End If
        End If
        CryptDestroyHash(HashHandle)
    End If
    CryptReleaseContext(Provider, 0)
    Return ResultText
End Function
#EndIf

Function SourceRevisionDigest(ByRef RawText As String) As String
#Ifdef __FB_WIN32__
    Dim As String DigestText = SourceRevisionDigestWindows(RawText)
    If Len(DigestText) = 64 Then Return DigestText
#EndIf
    Return SourceRevisionDigestPortable(RawText)
End Function

#EndIf
' end of fb_linter_source_digest.bi
