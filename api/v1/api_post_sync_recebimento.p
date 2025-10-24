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
{utp/ut-api-action.i piPostSyncReceb POST /~*}
{utp/ut-api-notfound.i}
{utp/ut-api-utils.i}
{rep/include/recebimento.i}

/* ========================================================================
   TEMP-TABLES: Estrutura correspondente ao JSON do Body
   ======================================================================== */

DEFINE TEMP-TABLE tt-response NO-UNDO
    FIELD success           AS LOGICAL INITIAL TRUE
    FIELD mes               AS CHARACTER
    FIELD itens-atualizados AS INTEGER.    
    
   
DEFINE DATASET dsDocto SERIALIZE-HIDDEN FOR tt-doc-fisico, tt-it-doc-fisico, tt-rat-lote
    DATA-RELATION drDocItens FOR tt-doc-fisico, tt-it-doc-fisico
        RELATION-FIELDS(cod-emitente, cod-emitente,
                       nro-docto, nro-docto,
                       serie-docto, serie-docto) NESTED
    DATA-RELATION drItemRateios FOR tt-it-doc-fisico, tt-rat-lote
        RELATION-FIELDS(cod-emitente,nro-docto,serie-docto,it-codigo,sequencia) NESTED.    
    

/* ========================================================================
   PROCEDURE piPostByBody
   Là o Body JSON, processa a conferància e retorna o resultado.
   ======================================================================== */
PROCEDURE piPostSyncReceb:    
    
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
    
    DEFINE VARIABLE lcJsonInput    AS LONGCHAR             NO-UNDO.
    
    DEFINE VARIABLE jsonErrorPayload AS JsonObject      NO-UNDO.
    DEFINE VARIABLE oApiResponse     AS JsonAPIResponse NO-UNDO.   
    
    DEFINE VARIABLE hDataset       AS HANDLE            NO-UNDO.    
    DEFINE VARIABLE pConflito      AS LOGICAL           NO-UNDO.
    DEFINE VARIABLE cErroType      AS CHARACTER         NO-UNDO.
    DEFINE VARIABLE cErroServico   AS CHARACTER         NO-UNDO.
    
    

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
    
    /* Pega o handle do DATASET definido no .i */
    hDataset = DATASET dsDocto:HANDLE.
    hDataset:READ-JSON('LONGCHAR', lcJsonInput, 'EMPTY') NO-ERROR.
    
    MESSAGE "Depois da leitura do json de entrada"
        VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
    
    //DATASET dsDocto:READ-JSON('LONGCHAR', lcJsonInput, 'EMPTY') NO-ERROR.
    //TEMP-TABLE tt-doc-fisico:READ-JSON('LONGCHAR', lcJsonInput, 'EMPTY') NO-ERROR.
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
            RowErrors.ErrorDescription = "Formato do JSON tt-doc-fisico de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".
    END.    
    IF NOT CAN-FIND(FIRST tt-it-doc-fisico) THEN
    DO:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON tt-it-doc-fisico de entrada (body) Ç inv†lido."
            RowErrors.ErrorSubType     = "INVALID_PAYLOAD".        
    END.
    IF NOT CAN-FIND(FIRST tt-rat-lote) THEN
    DO:
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = 1000
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Formato do JSON tt-rat-lote de entrada (body) Ç inv†lido."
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
    
        RUN rep/services/recebimento/recebimento_sync.p PERSISTENT SET h-handle.
                
        RUN pi-validarVersoes IN h-handle(INPUT-OUTPUT TABLE tt-doc-fisico,
                                          INPUT-OUTPUT TABLE tt-it-doc-fisico,
                                          INPUT-OUTPUT TABLE tt-rat-lote,
                                          OUTPUT cErroServico,
                                          OUTPUT cErroType,
                                          OUTPUT pConflito).    
        
        /* ? Se der erro (conflito), cai no CATCH */
        IF ERROR-STATUS:ERROR THEN DO:
            /* Erro foi disparado - ser† tratado no CATCH */
            MESSAGE "?? pi-validarVersoes retornou erro" SKIP
                    "pConflito: " pConflito SKIP
                    "cErroType: " cErroType SKIP
                    "cErroServico: " cErroServico
                VIEW-AS ALERT-BOX WARNING.
            
            /* Foráar THROW para cair no CATCH */
            UNDO, THROW NEW Progress.Lang.AppError(cErroServico, 409).
        END.
        
        /* ? Se RETURN-VALUE n∆o Ç OK, tambÇm Ç erro */
        IF RETURN-VALUE <> "OK" THEN DO:
            MESSAGE "?? pi-validarVersoes n∆o retornou OK: " RETURN-VALUE
                VIEW-AS ALERT-BOX WARNING.
            UNDO, THROW NEW Progress.Lang.AppError(RETURN-VALUE, 0).
        END.
        
        RUN pi-atualizarItens IN h-handle(INPUT-OUTPUT TABLE tt-doc-fisico,
                                          INPUT-OUTPUT TABLE tt-it-doc-fisico,
                                          INPUT-OUTPUT TABLE tt-rat-lote,
                                          OUTPUT cErroServico,
                                          OUTPUT cErroType).
                                          
        MESSAGE "Return-value pi-atualizarItens" RETURN-VALUE
            VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
                                          
        /* ? Se der erro (conflito), cai no CATCH */
        IF ERROR-STATUS:ERROR THEN DO:
            /* Erro foi disparado - ser† tratado no CATCH */
            MESSAGE "?? pi-atualizarItens retornou erro" SKIP
                    "pConflito: " pConflito SKIP
                    "cErroType: " cErroType SKIP
                    "cErroServico: " cErroServico
                VIEW-AS ALERT-BOX WARNING.
            
            /* Foráar THROW para cair no CATCH */
            UNDO, THROW NEW Progress.Lang.AppError(cErroServico, 409).
        END.    
        /* ? Se RETURN-VALUE n∆o Ç OK, tambÇm Ç erro */
        IF RETURN-VALUE <> "OK" THEN DO:
            MESSAGE "?? pi-atualizarItens n∆o retornou OK: " RETURN-VALUE
                VIEW-AS ALERT-BOX WARNING.
            UNDO, THROW NEW Progress.Lang.AppError(RETURN-VALUE, 0).
        END.
               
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
    
        MESSAGE "Sucesso na atualizar validar item e no atualizar item"
            VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
            
        DEFINE VARIABLE jsonRespAux  AS JsonArray  NO-UNDO.
        DEFINE VARIABLE hDocto       AS HANDLE     NO-UNDO.
        
        // Substitua L. 253 por:
        DEFINE VARIABLE lcJsonOutput AS LONGCHAR NO-UNDO.
        hDataset:WRITE-JSON('LONGCHAR', lcJsonOutput, TRUE) NO-ERROR.
        MESSAGE ERROR-STATUS:GET-MESSAGE(1) VIEW-AS ALERT-BOX. // Esta mensagem revelar† o campo (223)
        // Se n∆o houver erro, use lcJsonOutput para criar o jsonResponse
        // jsonResponse:READ('LONGCHAR', lcJsonOutput).

        
        //hDataset     = DATASET dsDocto:HANDLE.        
        //jsonRespAux  = NEW PROGRESS.Json.objectModel.JSONArray().
        //jsonResponse = NEW PROGRESS.Json.objectModel.JSONObject().
        jsonResponse:READ('LONGCHAR', lcJsonOutput).
        jsonRespAux:ADD(jsonResponse).
        jsonOutput = JsonAPIResponseBuilder:OK(jsonRespAux, FALSE).    
        
    END.
    CATCH e AS Progress.Lang.Error:   
        DEFINE VARIABLE cMensagemErro AS CHAR NO-UNDO.
        
        IF e:NumMessages > 0 THEN        
            ASSIGN cMensagemErro = e:GetMessage(1).        
        ELSE
            ASSIGN cMensagemErro = "Erro sem mensagem detalhada".
        
        MESSAGE "? CATCH ativado!" SKIP
                "NumMessages: " e:NumMessages SKIP
                "Mensagem: " cMensagemErro SKIP
                "cErroType: " cErroType SKIP
                "pConflito: " pConflito
            VIEW-AS ALERT-BOX ERROR.
        IF cErroType = "CONFLICT" OR pConflito = YES THEN
        DO:
            IF NOT CAN-FIND(FIRST RowErrors NO-LOCK) THEN
            DO:
                CREATE RowErrors.
                ASSIGN
                    RowErrors.ErrorNumber      = 409
                    RowErrors.ErrorType        = "CONFLICT"
                    RowErrors.ErrorDescription = IF cErroServico <> "" THEN cErroServico
                                                 ELSE cMensagemErro
                    RowErrors.ErrorSubType     = "CONFLICT".                                                 
            END.        
        
            // Construir respota 409 + dados atualizados        
            ASSIGN jsonErrorPayload = NEW JsonObject().
            jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
            
            //Adicionar dados atualizados ao reponse
            DEFINE VARIABLE jsonDataArray  AS JsonArray  NO-UNDO.
            ASSIGN jsonDataArray = NEW JsonArray().
            
            hDataset     = DATASET dsDocto:HANDLE.
            jsonResponse = NEW JsonObject().
            jsonResponse:READ(INPUT hDataSet).
            jsonDataArray:ADD(jsonResponse).
                    
            //Criar response com erro + dados 
            ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).
            oApiResponse:setStatus(409).        
            ASSIGN jsonOutput = oApiResponse:createJsonResponse().
        END.
        ELSE DO:
            /*Erro genÇrico*/
            CREATE RowErrors.
            ASSIGN
                RowErrors.ErrorNumber      = 9999
                RowErrors.ErrorType        = "Error Progress"
                RowErrors.ErrorDescription = IF cErroServico <> "" THEN cErroServico
                                             ELSE cMensagemErro
                RowErrors.ErrorSubType     = "INTERNAL_ERROR".
            
            ASSIGN 
                jsonErrorPayload = NEW JsonObject().
                jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
            ASSIGN 
                oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).
                oApiResponse:setStatus(500).
            ASSIGN 
                jsonOutput = oApiResponse:createJsonResponse().                                                
        END.
    END CATCH.    
    FINALLY:
        DELETE OBJECT oPayLoad NO-ERROR.
        DELETE OBJECT h-handle NO-ERROR.
        RETURN "OK".
    END FINALLY.        
    
END PROCEDURE.
