' Project: fb-linter tests
' File: test_source_digest_native.bas
' Purpose: Exercise source revision hashing against known SHA-256 values.
' Responsibilities: Empty, multi-block, embedded NUL and padding boundaries.
' This file intentionally does NOT test source decoding or the semantic reader.
#Lang "fb"
#Include Once "../src/fb_linter_source_digest.bi"

Dim As String TextValue = ""
If SourceRevisionDigest(TextValue) <> "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" Then End 1
TextValue = "abc"
If SourceRevisionDigest(TextValue) <> "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" Then End 2
TextValue = "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"
If SourceRevisionDigest(TextValue) <> "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1" Then End 3
TextValue = String(1000000, "a")
If SourceRevisionDigest(TextValue) <> "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0" Then End 4
For TextLength As Integer = 0 To 129
    TextValue = String(TextLength, Chr(0))
    Print TextLength; ":"; SourceRevisionDigest(TextValue)
Next TextLength
Print "source-digest-native-pass"
End 0
' end of test_source_digest_native.bas
