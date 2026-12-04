' Project: fb-linter lexical qualification
' File: punctuation-qb-data-proof-096.bas
' Purpose: Prove that QB DATA punctuation can belong to stored string data.
' Responsibilities: Native compile-only evidence and a formatting counterexample.
' This file intentionally does NOT execute, change DATA values or test linking.
#lang "qb"

Dim text As String
Data left ( middle ) right ; value, next
Read text
Print text

' end of punctuation-qb-data-proof-096.bas
