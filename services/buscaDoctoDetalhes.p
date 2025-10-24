/*-------------------------------------------------------------------------
   Arquivo: rep/services/buscaDoctoDetalhes.p
   Purpose: Serviáo que busca detalhes completos de um documento
--------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

/* Dataset (mesma definiá∆o da API) */
DEFINE TEMP-TABLE tt-doc-fisico NO-UNDO
    FIELD cod-estabel  LIKE doc-fisico.cod-estabel
    FIELD cod-emitente LIKE doc-fisico.cod-emitente
    FIELD nome-abrev   LIKE emitente.nome-abrev
    FIELD nro-docto    LIKE doc-fisico.nro-docto
    FIELD serie-docto  LIKE doc-fisico.serie-docto
    FIELD dt-emissao   LIKE doc-fisico.dt-emissao 
    FIELD tipo-nota    LIKE doc-fisico.tipo-nota
    FIELD situacao     LIKE doc-fisico.situacao
    FIELD status-atual AS CHARACTER
    FIELD total-items  AS INTEGER.

DEFINE TEMP-TABLE tt-it-doc-fisico NO-UNDO    
    FIELD cod-emitente   LIKE it-doc-fisico.cod-emitente
    FIELD nro-docto      LIKE it-doc-fisico.nro-docto
    FIELD serie-docto    LIKE it-doc-fisico.serie-docto
    FIELD sequencia      LIKE it-doc-fisico.sequencia
    FIELD it-codigo      LIKE it-doc-fisico.it-codigo
    FIELD desc-item      LIKE item.desc-item
    FIELD quantidade     LIKE it-doc-fisico.quantidade
    FIELD un             LIKE it-doc-fisico.un          
    FIELD controla-lote  AS LOGICAL
    FIELD controla-ender AS LOGICAL
    FIELD qtde-conferida AS DECIMAL DECIMALS 4
    FIELD numero-ordem   LIKE ordem-compra.numero-ordem
    FIELD num-pedido     LIKE ordem-comrpa.num-pedido.

DEFINE TEMP-TABLE tt-rat-lote NO-UNDO    
    FIELD cod-emitente LIKE rat-lote.cod-emitente
    FIELD nro-docto    LIKE rat-lote.nro-docto
    FIELD serie-docto  LIKE rat-lote.serie-docto
    FIELD sequencia    LIKE rat-lote.sequencia
    FIELD lote         LIKE rat-lote.lote    
    FIELD dt-vali-lote LIKE rat-lote.dt-vali-lote
    FIELD cod-refer    LIKE rat-lote.cod-refer
    FIELD quantidade   LIKE rat-lote.quantidade
    FIELD cod-localiz  LIKE rat-lote.cod-localiz
    FIELD cod-depos    LIKE rat-lote.cod-depos
    FIELD it-codigo    LIKE rat-lote.it-codigo.
    

DEFINE DATASET dsDoctoDetalhes FOR tt-doc-fisico, tt-it-doc-fisico, tt-rat-lote
    DATA-RELATION drDocItens FOR tt-doc-fisico, tt-it-doc-fisico
        RELATION-FIELDS(cod-emitente, cod-emitente,
                       nro-docto, nro-docto,
                       serie-docto, serie-docto) NESTED
    DATA-RELATION drItemRateios FOR tt-it-doc-fisico, tt-rat-lote
        RELATION-FIELDS(cod-emitente, cod-emitente,                            
                       nro-docto, nro-docto,
                       serie-docto, serie-docto,
                       it-codigo, it-codigo,
                       sequencia, sequencia) NESTED.

PROCEDURE pi-busca-detalhes:
    DEFINE INPUT  PARAMETER pCodEstab    AS CHARACTER NO-UNDO.
    DEFINE INPUT  PARAMETER pCodEmitente AS INTEGER NO-UNDO.
    DEFINE INPUT  PARAMETER pNroDocto    AS CHARACTER NO-UNDO.
    DEFINE INPUT  PARAMETER pSerieDocto  AS CHARACTER NO-UNDO.
    DEFINE OUTPUT PARAMETER DATASET FOR dsDoctoDetalhes.
    DEFINE OUTPUT PARAMETER pErro        AS CHARACTER FORMAT "x(300)" NO-UNDO.
    
    DEFINE VARIABLE iContaItens AS INTEGER NO-UNDO.
    
    ASSIGN pErro = "".
    
    /* Limpa dataset */
    EMPTY TEMP-TABLE tt-doc-fisico.
    EMPTY TEMP-TABLE tt-it-doc-fisico.
    EMPTY TEMP-TABLE tt-rat-lote.
    
    /* ========================================== */
    /* 1. BUSCAR CABEÄALHO DO DOCUMENTO          */
    /* ========================================== */
    
    FIND FIRST doc-fisico NO-LOCK
         WHERE doc-fisico.cod-estabel  = pCodEstab
           AND doc-fisico.cod-emitente = pCodEmitente
           AND doc-fisico.nro-docto    = pNroDocto
           AND doc-fisico.serie-docto  = pSerieDocto NO-ERROR.
    
    IF NOT AVAILABLE doc-fisico THEN DO:
        ASSIGN pErro = "Documento n∆o encontrado.".
        RETURN.
    END.
    
    /* Busca emitente/fornecedor */
    FIND FIRST emitente NO-LOCK
         WHERE emitente.cod-emitente = doc-fisico.cod-emitente NO-ERROR.
    
    /* Cria registro do documento */
    CREATE tt-doc-fisico.
    BUFFER-COPY doc-fisico TO tt-doc-fisico.
    
    ASSIGN 
        tt-doc-fisico.nome-abrev   = (IF AVAILABLE emitente THEN emitente.nome-abrev ELSE "")
        tt-doc-fisico.status-atual = "Pendente". /* Ajuste conforme sua regra */
    
    /* ========================================== */
    /* 2. BUSCAR ITENS DO DOCUMENTO               */
    /* ========================================== */
    
    FOR EACH it-doc-fisico NO-LOCK
        WHERE it-doc-fisico.cod-emitente = doc-fisico.cod-emitente
          AND it-doc-fisico.nro-docto    = doc-fisico.nro-docto
          AND it-doc-fisico.serie-docto  = doc-fisico.serie-docto:
        
        iContaItens = iContaItens + 1.
        
        /* Busca dados do item */
        FIND FIRST item NO-LOCK
             WHERE item.it-codigo = it-doc-fisico.it-codigo NO-ERROR.
        
        /* Cria registro do item */
        CREATE tt-it-doc-fisico.
        BUFFER-COPY it-doc-fisico TO tt-it-doc-fisico.
        
        ASSIGN
            tt-it-doc-fisico.desc-item      = (IF AVAILABLE item THEN item.desc-item ELSE "")
            tt-it-doc-fisico.controla-lote  = IF AVAILABLE item AND item.tipo-con-est = 3 THEN TRUE ELSE FALSE
            tt-it-doc-fisico.controla-ender = FALSE
            tt-it-doc-fisico.qtde-conferida = 0.
        
        /* ========================================== */
        /* 3. BUSCAR RATEIOS/LOTES DO ITEM            */
        /* ========================================== */
        
        FOR EACH rat-lote NO-LOCK
            WHERE rat-lote.cod-emitente = it-doc-fisico.cod-emitente
              AND rat-lote.nro-docto    = it-doc-fisico.nro-docto
              AND rat-lote.serie-docto  = it-doc-fisico.serie-docto
              AND rat-lote.it-codigo    = it-doc-fisico.it-codigo
              AND rat-lote.sequencia    = it-doc-fisico.sequencia:
            
            /* Cria registro do rateio */
            CREATE tt-rat-lote.
            BUFFER-COPY rat-lote TO tt-rat-lote.
        END.
    END.
    
    /* Atualiza total de itens */
    ASSIGN tt-doc-fisico.total-items = iContaItens.
    
END PROCEDURE.

RETURN "OK".
