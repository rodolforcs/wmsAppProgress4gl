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
{utp/ut-api-action.i piPostRecebimento POST /~*}
{utp/ut-api-notfound.i}
{utp/ut-api-utils.i}
{rep/include/recebimento.i}

/* ========================================================================
   TEMP-TABLES: Estrutura correspondente ao JSON do Body
   ======================================================================== */

/* Temp table com os dados dos documentos encontrados*/    
DEFINE TEMP-TABLE tt-param 
    FIELD cod-estabel  LIKE doc-fisico.cod-estabel
    FIELD nro-docto    LIKE doc-fisico.nro-docto
    FIELD serie-docto  LIKE doc-fisico.serie-docto
    FIELD cod-emitente LIKE doc-fisico.cod-emitente.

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
PROCEDURE piPostRecebimento:    
    
    DEFINE INPUT  PARAMETER jsonInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAMETER jsonOutput AS JsonObject NO-UNDO.

    DEFINE VARIABLE oRequestParser AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE oPayLoad       AS JsonObject NO-UNDO.
    DEFINE VARIABLE jsonResponse   AS JsonObject NO-UNDO.
    DEFINE VARIABLE cCodEstabel    AS CHARACTER NO-UNDO.
    DEFINE VARIABLE iCodEmitente   AS INTEGER NO-UNDO.
    DEFINE VARIABLE cNroDocto      AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cSerieDocto    AS CHARACTER NO-UNDO.
    DEFINE VARIABLE h-handle       AS HANDLE NO-UNDO.
    DEFINE VARIABLE cErroServico   AS CHARACTER NO-UNDO.
    DEFINE VARIABLE lcJsonInput    AS LONGCHAR             NO-UNDO.
    
    DEFINE VARIABLE jsonErrorPayload AS JsonObject      NO-UNDO.
    DEFINE VARIABLE oApiResponse     AS JsonAPIResponse NO-UNDO.   
    
    DEFINE VARIABLE hds_docto      AS HANDLE NO-UNDO.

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
    //DATASET dsDocto:READ-JSON('LONGCHAR', lcJsonInput, 'EMPTY') NO-ERROR.
    TEMP-TABLE tt-param:READ-JSON('LONGCHAR', lcJsonInput, 'EMPTY') NO-ERROR.
    IF ERROR-STATUS:ERROR THEN
    DO:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON dataset de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".    
    END.        
    IF NOT CAN-FIND(tt-param) THEN
    DO:    
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON tt-param de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".
    END.    
    /************************************************************************
     * PASSO 2: VALIDAÄ«O DOS PAR∂METROS
     ************************************************************************/
    IF NOT CAN-FIND(FIRST RowErrors NO-LOCK) THEN DO:
        /* Valida documento */
        FIND FIRST tt-param NO-LOCK NO-ERROR.
        IF NOT AVAILABLE tt-param OR
           tt-param.cod-emitente = 0 OR
           tt-param.nro-docto = "" THEN DO:
            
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
    
        RUN rep/services/recebimento/recebimento_iniciar.p PERSISTENT SET h-handle.
        
        RUN pi-iniciar-recebimento IN h-handle(INPUT  TABLE tt-param,
                                               OUTPUT TABLE tt-doc-fisico,
                                               OUTPUT TABLE tt-it-doc-fisico,
                                               OUTPUT TABLE tt-rat-lote,
                                               OUTPUT cErroServico).                                               
        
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
        DEFINE VARIABLE jsonRespAux  AS JsonArray  NO-UNDO.
        
        hds_docto = DATASET dsDocto:HANDLE.        
        jsonRespAux  = NEW PROGRESS.Json.objectModel.JSONArray().
        jsonResponse = NEW PROGRESS.Json.objectModel.JSONObject().
        jsonResponse:READ(INPUT hds_docto).
        jsonRespAux:ADD(jsonResponse).
        jsonOutput = JsonAPIResponseBuilder:OK(jsonRespAux, FALSE).    
        
    END.
    CATCH e AS Progress.Lang.Error:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 9999
            RowErrors.ErrorType        = "Error Progress"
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
        DELETE OBJECT h-handle NO-ERROR.
        RETURN "OK".
    END FINALLY.        
    
END PROCEDURE.
