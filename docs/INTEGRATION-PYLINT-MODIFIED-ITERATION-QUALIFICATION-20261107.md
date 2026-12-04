# Pylint dictionary and set mutation checks (2026-11-07)

Two deferred Pylint entries are now recorded as not applicable to FreeBASIC source lint: E4702 (modified-iterating-dict) and E4703 (modified-iterating-set).

Pylint defines E4702 and E4703 for structural changes to Python built-in dict and set during iteration, which raise Python RuntimeError. FreeBASIC's language documentation describes its built-in data types and programmer-defined UDTs; the language has no compiler-provided dictionary or set type with that runtime contract. This is a scoped applicability inference. Programmer-defined collections may have their own invalidation behavior, and a generic iterator-mutation analysis remains separate work.

The decision does not disposition Pylint's list-specific check or claim a general guarantee about mutation during FreeBASIC iteration. No linter/compiler source or executable changed. The inventory generator completed successfully with 3,105 entries, zero unreviewed entries, and 431 open entries. The installed linter SHA-256 remains 5C5C1AF1FCC4A7A0384142C8C25CA5ECC90EF335E806B81A2C49F0CF5F2400FA. Machine-readable details and inventory hash are in INTEGRATION-PYLINT-MODIFIED-ITERATION-QUALIFICATION-20261107.json.

Sources: Pylint E4702 (https://pylint.readthedocs.io/en/v4.0.8/user_guide/messages/error/modified-iterating-dict.html), Pylint E4703 (https://pylint.readthedocs.io/en/v4.0.8/user_guide/messages/error/modified-iterating-set.html), and FreeBASIC language overview (https://www.freebasic.net/about.html).
