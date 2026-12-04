' Project: FBLint include-cycle regression fixtures
' -------------------------------------------------
' File: conditional_a.bi
' Purpose: Add a conditional edge to the cycle.
#if defined(FBL_INCLUDE_CYCLE_TEST)
#include "conditional_b.bi"
#endif
' end of conditional_a.bi
