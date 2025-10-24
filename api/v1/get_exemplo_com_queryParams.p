/*-------------------------------------------------------------------------
   Arquivo: api_get_nota_fiscal.p
   Purpose: API que busca os dados de uma Nota Fiscal para recebimento.
--------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

/* --- Includes do Framework --- */
{utp/ut-api.i}
/* O endpoint ‚ definido aqui */
{utp/ut-api-action.i piGetNotaFiscal GET /api/estoque/v1/notas-fiscais/~*}
{utp/ut-api-notfound.i}
{utp/ut-api-utils.i}

/* --- Defini‡äes de Temp-Tables --- */
/* Parƒmetros de entrada para o servi‡o de neg¢cio */
DEFINE TEMP-TABLE tt-param-nota NO-UNDO
    FIELD numero-nota    AS CHARACTER
    FIELD serie-nota     AS CHARACTER
    FIELD cod-fornecedor AS CHARACTER.

/* Temp-table para o cabe‡alho da nota (retorno do servi‡o) */
DEFINE TEMP-TABLE tt-nota-fiscal-cabec NO-UNDO
    FIELD numeroNota          AS CHARACTER
    FIELD serie               AS CHARACTER
    FIELD dataEmissao         AS DATETIME-TZ
    FIELD nomeFornecedor      AS CHARACTER
    FIELD status              AS CHARACTER.

/* Temp-table para os itens da nota (retorno do servi‡o) */
DEFINE TEMP-TABLE tt-nota-fiscal-itens NO-UNDO
    FIELD codigoItem          AS CHARACTER
    FIELD descricao           AS CHARACTER
    FIELD quantidadeEsperada  AS DECIMAL
    FIELD unidadeMedida       AS CHARACTER.

/* ========================================================================
   PROCEDURE piGetNotaFiscal
   Lˆ os parƒmetros, chama o servi‡o e retorna o resultado.
   ======================================================================== */
PROCEDURE piGetNotaFiscal:

    DEFINE INPUT  PARAMETER jsonInput  AS JsonObject NO-UNDO.
    DEFINE OUTPUT PARAMETER jsonOutput AS JsonObject NO-UNDO.

    DEFINE VARIABLE oQueryParams AS JsonObject NO-UNDO.
    DEFINE VARIABLE oParser      AS JsonAPIRequestParser NO-UNDO.
    DEFINE VARIABLE cNumeroNota  AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cSerieNota   AS CHARACTER NO-UNDO.
    DEFINE VARIABLE hServico     AS HANDLE NO-UNDO.
    DEFINE VARIABLE cErroServico AS CHARACTER NO-UNDO.

    EMPTY TEMP-TABLE RowErrors.

    /* --- PASSO 1: Extrair Parƒmetros da URL --- */
    oParser = NEW JsonAPIRequestParser(jsonInput).
    oQueryParams = oParser:getQueryParams().

    IF oQueryParams:Has("numero-nota") THEN
        cNumeroNota = oQueryParams:GetJsonArray("numero-nota"):GetCharacter(1).

    IF oQueryParams:Has("serie-nota") THEN
        cSerieNota = oQueryParams:GetJsonArray("serie-nota"):GetCharacter(1).

    /* --- PASSO 2: Validar Parƒmetros Obrigat¢rios --- */
    IF cNumeroNota = "" THEN DO:
        RUN ut_createRowError(INPUT 1001, INPUT "Parƒmetro 'numero-nota' ‚ obrigat¢rio.").
    END.
    ELSE DO:
        /* --- PASSO 3: Chamar o Servi‡o de Neg¢cio --- */
        EMPTY TEMP-TABLE tt-param-nota.
        CREATE tt-param-nota.
        ASSIGN
            tt-param-nota.numero-nota = cNumeroNota
            tt-param-nota.serie-nota  = cSerieNota.

        /* Substitua 'estoque/services/buscaNota.p' pelo seu programa real */
        RUN estoque/services/buscaNota.p PERSISTENT SET hServico.
        RUN pi-busca-nota-fiscal IN hServico (
            INPUT  TABLE tt-param-nota,
            OUTPUT TABLE tt-nota-fiscal-cabec,
            OUTPUT TABLE tt-nota-fiscal-itens,
            OUTPUT cErroServico
        ).
        DELETE PROCEDURE hServico.

        IF cErroServico <> "" THEN
            RUN ut_createRowError(INPUT 1002, INPUT cErroServico).
    END.

    /* --- PASSO 4: Construir a Resposta JSON --- */
    IF CAN-FIND(FIRST RowErrors) THEN DO:
        /* Caminho de Erro: Retorna 400 Bad Request com a mensagem */
        jsonOutput = JsonAPIResponseBuilder:BadRequest(INPUT TABLE RowErrors).
    END.
    ELSE DO:
        /* Caminho de Sucesso: Monta o JSON aninhado */
        DEFINE VARIABLE oNotaFiscal AS JsonObject NO-UNDO.
        DEFINE VARIABLE oItensArray AS JsonArray  NO-UNDO.

        oNotaFiscal = NEW JsonObject().
        oItensArray = NEW JsonArray().

        /* Converte as temp-tables para JSON */
        oNotaFiscal:Read(TEMP-TABLE tt-nota-fiscal-cabec:HANDLE).
        oItensArray:Read(TEMP-TABLE tt-nota-fiscal-itens:HANDLE).

        /* Aninha o array de itens dentro do objeto do cabe‡alho */
        oNotaFiscal:Add("itensDaNota", oItensArray).

        /* Cria a resposta 200 OK com o objeto completo */
        jsonOutput = JsonAPIResponseBuilder:OK(oNotaFiscal, FALSE).
    END.

END PROCEDURE.
