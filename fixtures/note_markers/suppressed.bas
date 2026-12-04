' Project: fb-linter comment fixtures
' File: suppressed.bas
' Purpose: Prove that each selected note policy consumes only its suppression.
' Responsibilities: Line, next-line and independent policy scopes.
' This file intentionally does NOT suppress legacy maintenance diagnostics.
#lang "fb"
' FIXME: fixed policy suppressed fblint: disable-line FBL-DOC-FIX-001 -- reviewed note EXPECT-FIX001-SUPPRESSED EXPECT-NOTE
' fblint: disable-next-line FBL-DOC-NOTE-001 -- reviewed note prefix
' TODO: only the prefix policy is suppressed EXPECT-FIX002 EXPECT-NOTE-SUPPRESSED
' HACK: selected marker still visible EXPECT-FIX004
' end of suppressed.bas
