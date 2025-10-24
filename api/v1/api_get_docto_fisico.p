/*-------------------------------------------------------------------------
   Arquivo: api_get_docto_fisico.p (VERSÇO REFATORADA)
   Pupose:  API que busca documentos fisicos pendentes de atualiza‡Æo usando GET 
--------------------------------------------------------------------------*/

/* --- Includes do Framework --- */
BLOCK-LEVEL ON ERROR UNDO, THROW.

{utp/ut-api.i}
{utp/ut-glob.i}
{utp/ut-api-action.i piGetDoctos GET /~*}
{utp/ut-api-notfound.i}
{utp/ut-api-utils.i}

/* --- Defini‡äes de Temp-Tables --- */
/* Parƒmetros de entrada pega documentos conforme filtros */
DEFINE TEMP-TABLE tt-param-doc-fisico NO-UNDO
    FIELD cod-estab-ini  AS CHARACTER
    FIELD cod-estab-fim  AS CHARACTER
    FIELD nro-docto-ini  AS CHARACTER
    FIELD nro-docto-fim  AS CHARACTER
    FIELD cod-emit-ini   AS INTEGER
    FIELD cod-emit-fim   AS INTEGER
    FIELD serie-docto-ini AS CHARACTER
    FIELD serie-docto-fim AS CHARACTER.
    
/* Temp table com os dados dos documentos encontrados*/    
/*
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
*/

DEFINE TEMP-TABLE tt-doc-fisico NO-UNDO LIKE cp-doc-fisico.
    
PROCEDURE piGetDoctos:

    DEFINE INPUT  PARAMETER jsonInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAMETER jsonOutput AS JsonObject NO-UNDO.

    DEFINE VARIABLE oQueryParams   AS JsonObject NO-UNDO.
    DEFINE VARIABLE oRequestParser AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE cCodEstabel    AS CHARACTER NO-UNDO.
    DEFINE VARIABLE h-handle       AS HANDLE NO-UNDO.
    DEFINE VARIABLE cErroServico   AS CHARACTER NO-UNDO.
    
    /**********************************************************
    * CAMINHO DE ERRO: Constr¢i uma resposta 400 Bad Request.
    **********************************************************/
    DEFINE VARIABLE jsonErrorPayload AS JsonObject      NO-UNDO.
    DEFINE VARIABLE oApiResponse     AS JsonAPIResponse NO-UNDO.
    
    EMPTY TEMP-TABLE RowErrors.
    
    oRequestParser = NEW JsonAPIRequestParser(jsonInput).
    oQueryParams   = oRequestParser:getQueryParams().

    IF oQueryParams:Has("cod-estabel") THEN
        cCodEstabel = oQueryParams:GetJsonArray("cod-estabel"):GetCharacter(1).

    /* --- PASSO 2: Chamar o Servi‡o de Neg¢cio --- */
    /* Substitua 'estoque/services/buscaDocsPendentes.p' pelo seu programa real */
    
    RUN rep/services/buscaDoctoFisicosPend.p PERSISTENT SET h-handle.
    
    RUN pi-busca-doctos-fisicos IN h-handle (
        INPUT  cCodEstabel,
        OUTPUT TABLE tt-doc-fisico,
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
    
    /* --- PASSO 3: Construir a Resposta JSON --- */
    IF CAN-FIND(FIRST RowErrors) THEN DO:
    
        /* 1. Cria um payload de erro a partir da temp-table RowErrors */
        ASSIGN jsonErrorPayload = NEW JsonObject().
        jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).

        /* 2. Cria a resposta HTTP, passando o payload de erro */
        ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).

        /* 3. Define o status HTTP para 400 */
        oApiResponse:setStatus(400).

        /* 4. Cria a sa¡da final para a rede */
        ASSIGN jsonOutput = oApiResponse:createJsonResponse().    
    END.
    ELSE DO:
        DEFINE VARIABLE jsonResponse AS JsonArray NO-UNDO.
        /**********************************************************
         * CAMINHO DE SUCESSO: Constr¢i uma resposta 200 OK.
         **********************************************************/
        /* Usa o builder padrÆo para a resposta 200 OK, que j  cria a
           estrutura com "items", "total", etc. */
        ASSIGN jsonResponse = NEW JsonArray().
        jsonResponse:READ(TEMP-TABLE tt-doc-fisico:HANDLE).
        jsonOutput = JsonAPIResponseBuilder:OK(jsonResponse, FALSE). 
        /*
        /* Caminho de Sucesso: Retorna a lista de documentos */
        jsonOutput = JsonAPIResponseBuilder:OK(INPUT TABLE tt-doc-fisico, FALSE).
        */
    END.
    CATCH e AS Progress.Lang.Error:         
        
        /* Bloco CATCH para capturar qualquer erro inesperado do Progress */
        CREATE RowErrors.
        ASSIGN
            RowErrors.ErrorNumber      = e:GetMessageNum(1)
            RowErrors.ErrorType        = "error"
            RowErrors.ErrorDescription = e:GetMessage(1)
            RowErrors.ErrorSubType     = "UNEXPECTED_ERROR".
        
        ASSIGN jsonErrorPayload = NEW JsonObject().
        jsonErrorPayload:READ(TEMP-TABLE RowErrors:HANDLE).
        
        /* 2. Cria a resposta HTTP, passando o payload de erro */
        ASSIGN oApiResponse = NEW JsonAPIResponse(jsonErrorPayload).

        /* 3. Define o status HTTP para 400 */
        oApiResponse:setStatus(400).        
        
        /* 4. Cria a sa¡da final para a rede */
        ASSIGN jsonOutput = oApiResponse:createJsonResponse().
            
        //RUN createJsonResponse(NEW JsonObject(), INPUT TABLE RowErrors, INPUT FALSE, OUTPUT jsonOutput).
    END CATCH.    
    FINALLY:
        /* Garante a limpeza do servi‡o persistente */
        IF VALID-HANDLE(h-handle) THEN DELETE PROCEDURE h-handle.
    END FINALLY.        

END PROCEDURE.
   


    





