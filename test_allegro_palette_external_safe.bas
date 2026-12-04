/'
    Project: fb-linter regression tests
    -----------------------------------

    File: test_allegro_palette_external_safe.bas

    Purpose:

        Preserve recognition of Allegro's public palette pointer.

    Responsibilities:

        - access one palette entry through the documented external pointer

    This file intentionally does NOT contain:

        - a local substitute declaration for the Allegro binding
        - executable graphics setup
'/

#Lang "fb"

Dim As Long CurrentColor = Palette_Color[0]

' end of test_allegro_palette_external_safe.bas
