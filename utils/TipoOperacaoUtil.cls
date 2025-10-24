    /*------------------------------------------------------------------------
File        : TipoOperacaoUtil
Purpose     : 
Syntax      : 
Description : Classe com metodos referentes ao campo Tipo Operacao (idi-tip-operac)
Author(s)   : Ederson Tonial
Created     : 21/02/2018
----------------------------------------------------------------------*/

USING Progress.Lang.*.

CLASS rep.utils.TipoOperacaoUtil:

    DEFINE VAR c-nome-tipo-oper AS CHAR EXTENT 99 NO-UNDO.
    DEFINE PUBLIC PROPERTY c-nat-operacao AS CHARACTER NO-UNDO
    GET.
    SET.

    /* Construtor */
    CONSTRUCTOR TipoOperacaoUtil():
    END.

    /* Retorna o nome do tipo de operacao
       Tipos de Operacao - docum-est.idi-tip-operac */
    METHOD PUBLIC CHAR getNomeTipoOper (idiTipOperac AS int):
        IF c-nome-tipo-oper[1] = "" THEN
            THIS-OBJECT:carregaNomesTipoOper().

        IF THIS-OBJECT:existeTipoOper(idiTipOperac) THEN
            RETURN c-nome-tipo-oper[idiTipOperac].
        ELSE
            RETURN c-nome-tipo-oper[99]. /* Nao Definido  */
    END METHOD.

    /* Tipos de Operacao - docum-est.idi-tip-operac */
    METHOD PRIVATE VOID carregaNomesTipoOper ():
        {utp/ut-liter.i NÆo_definido * }
        ASSIGN c-nome-tipo-oper[99] = RETURN-VALUE.

        {utp/ut-liter.i Compra * }
        ASSIGN c-nome-tipo-oper[1] = RETURN-VALUE.
        
        {utp/ut-liter.i Devolu‡Æo * }
        ASSIGN c-nome-tipo-oper[2] = RETURN-VALUE.

        {utp/ut-liter.i Transferˆncia * }
        ASSIGN c-nome-tipo-oper[3] = RETURN-VALUE.

        {utp/ut-liter.i Entrada_Benef * }
        ASSIGN c-nome-tipo-oper[4] = RETURN-VALUE.

        {utp/ut-liter.i Retorno_Benef * }
        ASSIGN c-nome-tipo-oper[5] = RETURN-VALUE.

        {utp/ut-liter.i Entrada_Consig * }
        ASSIGN c-nome-tipo-oper[6] = RETURN-VALUE.
    
        {utp/ut-liter.i Fatura_Consig * }
        ASSIGN c-nome-tipo-oper[7] = RETURN-VALUE.

        {utp/ut-liter.i Devolu‡Æo_Consig * }
        ASSIGN c-nome-tipo-oper[8] = RETURN-VALUE.

        {utp/ut-liter.i Devolu‡Æo_Consig_Simbol * }
        ASSIGN c-nome-tipo-oper[9] = RETURN-VALUE.

        {utp/ut-liter.i Nota_de_Rateio * }
        ASSIGN c-nome-tipo-oper[10] = RETURN-VALUE.

        {utp/ut-liter.i Material_Agregado * }
        ASSIGN c-nome-tipo-oper[11] = RETURN-VALUE.

        {utp/ut-liter.i Reajuste_Pre‡o_Consig * }
        ASSIGN c-nome-tipo-oper[12] = RETURN-VALUE.

        {utp/ut-liter.i Provis¢ria_Armazenagem * }
        ASSIGN c-nome-tipo-oper[13] = RETURN-VALUE.

        {utp/ut-liter.i Definitiva_Armazenagem * }
        ASSIGN c-nome-tipo-oper[14] = RETURN-VALUE.

        {utp/ut-liter.i Regulariza‡Æo_Armazenagem * }
        ASSIGN c-nome-tipo-oper[15] = RETURN-VALUE.

        {utp/ut-liter.i Produto_Armazenado * }
        ASSIGN c-nome-tipo-oper[16] = RETURN-VALUE.

        {utp/ut-liter.i Doa‡Æo * }
        ASSIGN c-nome-tipo-oper[17] = RETURN-VALUE.
    END METHOD.

    METHOD PUBLIC LOG existeTipoOper (idiTipOperac AS int):
        RETURN (idiTipOperac > 0 AND idiTipOperac <= 17).
    END METHOD.

    METHOD PUBLIC INT defaultTipoOper (c-nat-oper AS CHAR):
        ASSIGN THIS-OBJECT:c-nat-operacao = c-nat-oper.
        return defaultTipoOper().
    END.

    METHOD PUBLIC INT defaultTipoOper ():
        IF THIS-OBJECT:c-nat-operacao = "" THEN
            RETURN 0.

        FIND FIRST natur-oper WHERE natur-oper.nat-operacao = THIS-OBJECT:c-nat-operacao NO-LOCK NO-ERROR.
        IF NOT AVAIL natur-oper THEN
            RETURN 0.

        IF natur-oper.transf THEN
            RETURN 3. /* Transferencia */
        ELSE DO:
            /* O valor do tipo operacao deve sempre ser  o valor do campo             **
            ** tp-oper-terc + 3, a nao ser que tp-oper-terc seja maior que 5          **
            ** (Drawback nao sao utilizados)                                          **
            ** Segue tabela:
              _______________________________________________________________________
             |Valor de tp-oper-terc |Valor  de tipo-nota |     Tipo da nota          |
             |=======================================================================|
             |          1           |          4         | Entrada Beneficiamento    |
             |          2           |          5         | Retorno Beneficiamento    |
             |          3           |          6         | Entrada Consignada        |
             |          4           |          7         | Fatura Consignada         |
             |          5           |          8   2     | Devolucao Consignada      |
             |          5           |          9   1     | Devolucao Consignada Simb |
             |          6            |         12        | Reajuste Preco            |
             ------------------------------------------------------------------------ */

            IF  natur-oper.terceiros 
            AND natur-oper.tp-oper-terc <= 6 THEN DO:
                IF natur-oper.tp-oper-terc = 5 AND natur-oper.idi-tip-devol-consig = 2 THEN  /*Devolucao Consig*/
                    RETURN 8. /* Devolucao Consig */
                ELSE IF natur-oper.tp-oper-terc = 5 AND natur-oper.idi-tip-devol-consig = 1 THEN  /*Devolucao Consig Simbol*/
                    RETURN 9. /*Devolucao Consig Simbol*/
                ELSE IF natur-oper.tp-oper-terc = 6 THEN
                    RETURN 12. /* Reajuste Preco */
                ELSE
                    RETURN natur-oper.tp-oper-terc + 3.
            END.
            ELSE DO:
                IF natur-oper.nota-rateio THEN
                    RETURN 10. /* Nota de Rateio */
                ELSE DO:
                    IF natur-oper.tipo-compra = 3 THEN   
                        RETURN 2. /* Devolucao Cliente */
                    ELSE IF natur-oper.tipo-compra = 4 THEN
                        RETURN 11. /* Material Agregado */
                END.
            END.
        END.
        
        RETURN 1. /* Compra */
    END METHOD.

END CLASS.

