/*-------------------------------------------------------------------------
   Arquivo: conferencia_post.p
   Pupose:  API que salva conferància de recebimento usando POST e Body JSON.
   
   Como Testar (Postman):
   - MÇtodo: POST
   - URL: http://.../api/estoque/v1/conferencia_post/
   - Body: (selecione raw e JSON)
     {
       "tt-doc-fisico": [
         {
           "cod-emitente": 1,
           "num-docto": "123456",
           "chave-documento": "abc123"
         }
       ],
       "tt-it-doc-fisico": [
         {
           "cod-emitente": 1,
           "num-docto": "123456",
           "seq-item": 1,
           "cod-item": "PROD001",
           "qtde-recebida": 100.0,
           "versao": 1,
           "alterado-local": true
         }
       ],
       "tt-rat-lote": [
         {
           "cod-emitente": 1,
           "num-docto": "123456",
           "seq-item": 1,
           "seq-rateio": 1,
           "cod-deposito": "DEP01",
           "cod-localiza": "A-01-01",
           "lote": "LOTE123",
           "dt-validade": "2025-12-31",
           "quantidade": 50.0
         }
       ]
     }
--------------------------------------------------------------------------*/
BLOCK-LEVEL ON ERROR UNDO, THROW.

{utp/ut-api.i}
{utp/ut-glob.i}
{utp/ut-api-action.i piPostByBody POST /~*}
{utp/ut-api-notfound.i}
{utp/ut-api-utils.i}

/* ========================================================================
   TEMP-TABLES: Estrutura correspondente ao JSON do Body
   ======================================================================== */

/* Temp table com os dados dos documentos encontrados*/    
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
    FIELD cod-emitente      LIKE it-doc-fisico.cod-emitente
    FIELD nro-docto         LIKE it-doc-fisico.nro-docto
    FIELD serie-docto       LIKE it-doc-fisico.serie-docto
    FIELD sequencia         LIKE it-doc-fisico.sequencia
    FIELD it-codigo         LIKE it-doc-fisico.it-codigo
    FIELD desc-item         LIKE item.desc-item
    FIELD quantidade        LIKE it-doc-fisico.quantidade
    FIELD un                LIKE it-doc-fisico.un          
    FIELD controla-lote     AS LOGICAL
    FIELD controla-ender    AS LOGICAL
    FIELD qtde-conferida    AS DECIMAL DECIMALS 4
    FIELD numero-ordem      LIKE ordem-compra.numero-ordem
    FIELD num-pedido        LIKE ordem-compra.num-pedido
    FIELD versao            AS INTEGER
    FIELD dt-ult-alter      AS DATE
    FIELD hr-ult-alter      AS CHAR
    FIELD usuario-ult-alter AS CHAR.
    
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
    
DEFINE TEMP-TABLE tt-response NO-UNDO
    FIELD success           AS LOGICAL INITIAL TRUE
    FIELD mes               AS CHARACTER
    FIELD itens-atualizados AS INTEGER.    
    
    
DEFINE DATASET dsDocto FOR tt-doc-fisico, tt-it-doc-fisico, tt-rat-lote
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
    

/* ========================================================================
   PROCEDURE piPostByBody
   Là o Body JSON, processa a conferància e retorna o resultado.
   ======================================================================== */
PROCEDURE piPostByBody:    
    
    DEFINE INPUT  PARAMETER jsonInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAMETER jsonOutput AS JsonObject NO-UNDO.
    
    /* --- Definiá∆o de Vari†veis --- */
    DEFINE VARIABLE oPayLoad       AS JsonObject           NO-UNDO.
    DEFINE VARIABLE oRequestParser AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE lcJsonInput    AS LONGCHAR             NO-UNDO.
    DEFINE VARIABLE jsonResponse   AS JsonArray            NO-UNDO.
    DEFINE VARIABLE iItensAtualizados AS INTEGER           NO-UNDO.
    
    DEFINE VARIABLE jsonErrorPayload AS JsonObject      NO-UNDO.
    DEFINE VARIABLE oApiResponse     AS JsonAPIResponse NO-UNDO.

    /* --- Inicializaá∆o e Limpeza --- */
    EMPTY TEMP-TABLE tt-doc-fisico.
    EMPTY TEMP-TABLE tt-it-doc-fisico.
    EMPTY TEMP-TABLE tt-rat-lote.
    EMPTY TEMP-TABLE RowErrors.

    /************************************************************************
     * PASSO 1: PARSE DO BODY DA REQUISIÄ«O                                 *
     ************************************************************************/
    oRequestParser = NEW JsonAPIRequestParser(jsonInput).
    oPayLoad       = oRequestParser:getPayLoad().
    lcJsonInput    = oPayLoad:GetJsonText().
    
    /* ? Là cada temp-table SEPARADAMENTE (n∆o usa dataset) */
    /* Isso permite JSON flat com m£ltiplos arrays na raiz */
    DATASET dsDocto:READ-JSON('LONGCHAR', lcJsonInput, 'EMPTY') NO-ERROR.
    IF ERROR-STATUS:ERROR THEN
    DO:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON dataset de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".    
    END.        
    IF NOT CAN-FIND(tt-doc-fisico) THEN
    DO:    
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON doc-fisico de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".
    END.        
    IF NOT CAN-FIND(tt-it-doc-fisico) THEN
    DO:    
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON it-doc-fisico de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".
    END.
    IF NOT CAN-FIND(tt-rat-lote) THEN
    DO:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON rat-lote de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".        
    END.    
    /************************************************************************
     * PASSO 2: VALIDAÄ«O DOS PAR∂METROS
     ************************************************************************/
    IF NOT CAN-FIND(FIRST RowErrors NO-LOCK) THEN DO:
        /* Valida documento */
        FIND FIRST tt-doc-fisico NO-LOCK NO-ERROR.
        IF NOT AVAILABLE tt-doc-fisico OR
           tt-doc-fisico.cod-emitente = 0 OR
           tt-doc-fisico.nro-docto = "" THEN DO:
            
            CREATE RowErrors.
            ASSIGN
                RowErrors.ErrorNumber      = 1001
                RowErrors.ErrorType        = "error"
                RowErrors.ErrorDescription = "Campos 'cod-emitente' e 'num-docto' s∆o obrigat¢rios."
                RowErrors.ErrorSubType     = "VALIDATION_ERROR".
        END.
    END.
    /************************************************************************
     * PASSO 3: EXECUÄ«O DA L‡GICA DE NEG‡CIO
     ************************************************************************/
    IF NOT CAN-FIND(FIRST RowErrors NO-LOCK) THEN DO:
    
        RUN rep/services/conferencia.p.        
        
        /* Busca o documento no banco */
        FIND FIRST doc-fisico NO-LOCK
             WHERE doc-fisico.cod-estabel  = tt-doc-fisico.cod-estabel
               AND doc-fisico.cod-emitente = tt-doc-fisico.cod-emitente 
               AND doc-fisico.nro-docto    = tt-doc-fisico.nro-docto
               AND doc-fisico.serie-docto  = tt-doc-fisico.serie-docto NO-ERROR.         
        IF NOT AVAILABLE doc-fisico THEN DO:
            CREATE RowErrors.
            ASSIGN
                RowErrors.ErrorNumber      = 1003
                RowErrors.ErrorType        = "error"
                RowErrors.ErrorDescription = "Documento n∆o encontrado."
                RowErrors.ErrorSubType     = "NOT_FOUND".
            UNDO, LEAVE.
        END.
        /*
        /* Processa cada item enviado */
        FOR EACH tt-it-doc-fisico NO-LOCK:
            
            FIND FIRST it-doc-fisico WHERE
                it-doc-fisico.cod-emitente = tt-it-doc-fisico.cod-emitente AND
                it-doc-fisico.num-docto = tt-it-doc-fisico.num-docto AND
                it-doc-fisico.seq-item = tt-it-doc-fisico.seq-item
                EXCLUSIVE-LOCK NO-ERROR.
            
            IF NOT AVAILABLE it-doc-fisico THEN DO:
                CREATE RowErrors.
                ASSIGN
                    RowErrors.ErrorNumber      = 1004
                    RowErrors.ErrorType        = "error"
                    RowErrors.ErrorDescription = "Item " + STRING(tt-it-doc-fisico.seq-item) + " n∆o encontrado."
                    RowErrors.ErrorSubType     = "NOT_FOUND".
                UNDO, LEAVE.
            END.
            
            /* ? CONTROLE DE VERS«O - Evita conflitos entre usu†rios */
            IF it-doc-fisico.versao <> tt-it-doc-fisico.versao THEN DO:
                CREATE RowErrors.
                ASSIGN
                    RowErrors.ErrorNumber      = 1005
                    RowErrors.ErrorType        = "error"
                    RowErrors.ErrorDescription = "Item " + STRING(tt-it-doc-fisico.seq-item) + 
                                                " foi alterado por outro usu†rio. Recarregue a tela."
                    RowErrors.ErrorSubType     = "CONFLICT".
                UNDO, LEAVE.
            END.
            
            /* Atualiza o item */
            ASSIGN
                it-doc-fisico.qtde-recebida = tt-it-doc-fisico.qtde-recebida
                it-doc-fisico.versao = it-doc-fisico.versao + 1  /* ? Incrementa vers∆o */
                iItensAtualizados = iItensAtualizados + 1.
            
            /* Processa rateios deste item */
            FOR EACH tt-rat-lote NO-LOCK WHERE
                tt-rat-lote.cod-emitente = tt-it-doc-fisico.cod-emitente AND
                tt-rat-lote.num-docto = tt-it-doc-fisico.num-docto AND
                tt-rat-lote.seq-item = tt-it-doc-fisico.seq-item:
                
                FIND FIRST rat-lote WHERE
                    rat-lote.cod-emitente = tt-rat-lote.cod-emitente AND
                    rat-lote.num-docto = tt-rat-lote.num-docto AND
                    rat-lote.seq-item = tt-rat-lote.seq-item AND
                    rat-lote.seq-rateio = tt-rat-lote.seq-rateio
                    EXCLUSIVE-LOCK NO-ERROR.
                
                IF NOT AVAILABLE rat-lote THEN DO:
                    /* Cria novo rateio */
                    CREATE rat-lote.
                    ASSIGN
                        rat-lote.cod-emitente = tt-rat-lote.cod-emitente
                        rat-lote.num-docto = tt-rat-lote.num-docto
                        rat-lote.seq-item = tt-rat-lote.seq-item
                        rat-lote.seq-rateio = tt-rat-lote.seq-rateio.
                END.
                
                /* Atualiza dados do rateio */
                ASSIGN
                    rat-lote.cod-deposito = tt-rat-lote.cod-deposito
                    rat-lote.cod-localiza = tt-rat-lote.cod-localiza
                    rat-lote.lote = tt-rat-lote.lote
                    rat-lote.dt-validade = tt-rat-lote.dt-validade
                    rat-lote.quantidade = tt-rat-lote.quantidade.
                
            END. /* FOR EACH tt-rat-lote */
            
        END. /* FOR EACH tt-it-doc-fisico */
        */
    END. /* TRANSACTION */

    /************************************************************************
     * PASSO 4: CONSTRUÄ«O DA RESPOSTA JSON
     ************************************************************************/
    IF CAN-FIND(FIRST RowErrors NO-LOCK) THEN DO:
        
        /* Retorna erro apropriado */
        FIND FIRST RowErrors NO-LOCK.
        
        /* Monta o payload de erro */
        ASSIGN jsonErrorPayload = NEW JsonObject().
        jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
        ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).
        
        /* Define o status HTTP de acordo com o tipo de erro */
        IF RowErrors.ErrorSubType = "CONFLICT" THEN DO:
            /* 409 Conflict - Item foi alterado por outro usu†rio */
            oApiResponse:setStatus(409).
        END.
        ELSE IF RowErrors.ErrorSubType = "NOT_FOUND" THEN DO:
            /* 404 Not Found - Documento ou item n∆o encontrado */
            oApiResponse:setStatus(404).
        END.
        ELSE IF RowErrors.ErrorSubType = "VALIDATION_ERROR" THEN DO:
            /* 400 Bad Request - Erro de validaá∆o (campos obrigat¢rios, formato inv†lido) */
            oApiResponse:setStatus(400).
        END.
        ELSE IF RowErrors.ErrorSubType = "INVALID_PAYLOAD" THEN DO:
            /* 400 Bad Request - JSON inv†lido */
            oApiResponse:setStatus(400).
        END.
        ELSE DO:
            /* 500 Internal Server Error - Erro n∆o tratado */
            oApiResponse:setStatus(500).
        END.        
        ASSIGN jsonOutput = oApiResponse:createJsonResponse().
    END.
    ELSE DO:
        /* Sucesso - Retorna quantidade de itens atualizados */        
        CREATE tt-response.
        ASSIGN
            tt-response.success           = TRUE
            tt-response.mes               = "Conferància salva com sucesso."
            tt-response.itens-atualizados = iItensAtualizados.
        
        ASSIGN jsonResponse = NEW JsonArray().
        jsonResponse:Read(TEMP-TABLE tt-response:HANDLE).
        jsonOutput = JsonAPIResponseBuilder:OK(jsonResponse, FALSE).
    END.
    CATCH e AS Progress.Lang.Error:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 9999
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = e:GetMessage(1)
            RowErrors.ErrorSubType     = "INTERNAL_ERROR".
        
        ASSIGN jsonErrorPayload = NEW JsonObject().
        jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
        ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).
        oApiResponse:setStatus(400).        
        ASSIGN jsonOutput = oApiResponse:createJsonResponse().
        
    END CATCH.    
    FINALLY:
        DELETE OBJECT oPayLoad NO-ERROR.
        RETURN "OK".
    END FINALLY.        
    
END PROCEDURE.
