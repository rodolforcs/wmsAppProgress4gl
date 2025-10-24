/*-------------------------------------------------------------------------
   Arquivo: api_get_docto_detalhes.p
   Purpose: API que busca detalhes completos de um documento (itens + rateios)
--------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

{utp/ut-api.i}
{utp/ut-glob.i}
{utp/ut-api-action.i piGetDetalhes GET /~*}
{utp/ut-api-notfound.i}
{utp/ut-api-utils.i}

/* Dataset (mesma defini‡Æo da API) */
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
                       
PROCEDURE piGetDetalhes:

    DEFINE INPUT  PARAMETER jsonInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAMETER jsonOutput AS JsonObject NO-UNDO.

    DEFINE VARIABLE oQueryParams   AS JsonObject NO-UNDO.
    DEFINE VARIABLE oRequestParser AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE cCodEstabel    AS CHARACTER NO-UNDO.
    DEFINE VARIABLE iCodEmitente   AS INTEGER NO-UNDO.
    DEFINE VARIABLE cNroDocto      AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cSerieDocto    AS CHARACTER NO-UNDO.
    DEFINE VARIABLE h-handle       AS HANDLE NO-UNDO.
    DEFINE VARIABLE cErroServico   AS CHARACTER NO-UNDO.
    
    DEFINE VARIABLE jsonErrorPayload AS JsonObject      NO-UNDO.
    DEFINE VARIABLE oApiResponse     AS JsonAPIResponse NO-UNDO.
    
    DEFINE VARIABLE hds_docto AS HANDLE            NO-UNDO.
    
    EMPTY TEMP-TABLE RowErrors.
    
    /* Pega parƒmetros da query string */
    oRequestParser = NEW JsonAPIRequestParser(jsonInput).
    oQueryParams   = oRequestParser:getQueryParams().

    IF oQueryParams:Has("cod-estabel") THEN
        cCodEstabel = oQueryParams:GetJsonArray("cod-estabel"):GetCharacter(1).
    
    IF oQueryParams:Has("cod-emitente") THEN
        iCodEmitente = int(oQueryParams:GetJsonArray("cod-emitente"):GetCharacter(1)).
    
    IF oQueryParams:Has("nro-docto") THEN
        cNroDocto = oQueryParams:GetJsonArray("nro-docto"):GetCharacter(1).
    
    IF oQueryParams:Has("serie-docto") THEN
        cSerieDocto = oQueryParams:GetJsonArray("serie-docto"):GetCharacter(1).
        
    /* Valida‡Æo de parƒmetros obrigat¢rios */
    IF cCodEstabel = "" OR cNroDocto = "" THEN DO:
        CREATE RowErrors.                
        ASSIGN
            RowErrors.ErrorNumber      = 1001
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = "Parƒmetros obrigat¢rios faltando: cod-estabel, nro-docto"
            RowErrors.ErrorSubType     = "VALIDATION_ERROR".
    END.

    IF NOT CAN-FIND(FIRST RowErrors) THEN DO:
        /* Chama o servi‡o de neg¢cio */
        RUN rep/services/buscaDoctoDetalhes.p PERSISTENT SET h-handle.
        
        RUN pi-busca-detalhes IN h-handle (
            INPUT  cCodEstabel,
            INPUT  iCodEmitente,
            INPUT  cNroDocto,
            INPUT  cSerieDocto,
            OUTPUT DATASET dsDoctoDetalhes,
            OUTPUT cErroServico
        ).
            
        IF cErroServico <> "" THEN DO:
            CREATE RowErrors.                
            ASSIGN
                RowErrors.ErrorNumber      = 1002
                RowErrors.ErrorType        = "error"
                RowErrors.ErrorDescription = cErroServico
                RowErrors.ErrorSubType     = "ERROR".             
        END.
    END.
    
    /* Construir resposta */
    IF CAN-FIND(FIRST RowErrors) THEN DO:
        ASSIGN jsonErrorPayload = NEW JsonObject().
        jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
        ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).
        oApiResponse:setStatus(400).
        ASSIGN jsonOutput = oApiResponse:createJsonResponse().    
    END.
    ELSE DO:
    
        DEFINE VARIABLE jsonResponse AS JsonObject NO-UNDO.
        DEFINE VARIABLE jsonRespAux  AS JsonArray  NO-UNDO.
        
        hds_docto = DATASET dsDoctoDetalhes:HANDLE. 
        
        jsonRespAux  = NEW PROGRESS.Json.objectModel.JSONArray().
        jsonResponse = NEW PROGRESS.Json.objectModel.JSONObject().
        jsonResponse:READ(INPUT hds_docto).
        jsonRespAux:ADD(jsonResponse).
        jsonOutput = JsonAPIResponseBuilder:OK(jsonRespAux, FALSE).
        
        /*
        /* Serializa o dataset aninhado */
        ASSIGN jsonResponse = NEW JsonArray().
        jsonResponse:READ(DATASET dsDoctoDetalhes:HANDLE).
        
        /* Retorna resposta 200 OK com o dataset */
        jsonOutput = JsonAPIResponseBuilder:OK(jsonResponse, FALSE).
        */
    END.    
    CATCH e AS Progress.Lang.Error:         
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = e:GetMessageNum(1)
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = e:GetMessage(1)
            RowErrors.ErrorSubType     = "UNEXPECTED_ERROR".
        
        ASSIGN jsonErrorPayload = NEW JsonObject().
        jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
        ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).
        oApiResponse:setStatus(400).        
        ASSIGN jsonOutput = oApiResponse:createJsonResponse().
    END CATCH.    
    FINALLY:
        IF VALID-HANDLE(h-handle) THEN DELETE PROCEDURE h-handle.
        RETURN "OK".
    END FINALLY.        
    
END PROCEDURE.

