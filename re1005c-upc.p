/*******************************************************************************
*** UPC DE tratamento Nota Fiscal - cadastrado no pgm BODI317
********************************************************************************/
{utp/ut-glob.i}
{include/i-epc200.i1} 

DEF INPUT PARAM p-ind-event AS CHAR NO-UNDO.
DEF INPUT-OUTPUT PARAM TABLE  FOR tt-epc.

DEF NEW GLOBAL SHARED VAR v_log_eai_habilit AS LOG NO-UNDO.

IF p-ind-event = "Numero-Nota" THEN DO:

    IF v_log_eai_habilit = NO THEN
       ASSIGN v_log_eai_habilit = YES.

END.

RETURN "OK".
