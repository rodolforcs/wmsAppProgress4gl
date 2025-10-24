/********************************************************************************
** Copyright DATASUL S.A. (1997)
** Todos os Direitos Reservados.
**
** Este fonte e de propriedade exclusiva da DATASUL, sua reproducao
** parcial ou total por qualquer meio, so podera ser feita mediante
** autorizacao expressa.
*******************************************************************************/
{include/i-prgvrs.i RE0905RPB 2.00.00.006}  /*** 010006 ***/
/*****************************************************************************
**       PROGRAMA: RE0905RPB.P
**       DATA....: Setembro/2018
**       AUTOR...: DATASUL DESENVOLVIMENTO DE SISTEMAS S.A.
**       OBJETIVO: Listagem Fichas de Contagem.
**       VERSAO..: 1.000.000 - Rodolfo.
*****************************************************************************/

define temp-table tt-param
    field destino          as integer
    field arquivo          as char
    field usuario          as char format "x(12)"
    field data-exec        as date
    field hora-exec        as integer
    field c-docto-ini      as char
    field c-docto-fim      as char
    field c-serie-ini      as char
    field c-serie-fim      as char
    field i-emitente-ini   as integer
    field i-emitente-fim   as integer
    field da-trans-ini     as date
    field da-trans-fim     as date
    field l-compra         as logical
    field l-devolucao      as logical
    field c-destino        as CHAR
    FIELD estab-ini        AS CHAR
    FIELD estab-fim        AS CHAR.
    
def temp-table tt-raw-digita
    field raw-digita as raw.

def input parameter raw-param as raw no-undo.
def input parameter table for tt-raw-digita.

{include/i-rpvar.i}

def var c-traco        as char format "x(70)" no-undo extent 12.
def var c-descricao    as char format "x(60)" no-undo init "".
def var c-tipo-nota    as char format "x(15)" no-undo.
def var c-linha-1      as char format "x(130)" no-undo.
def var c-linha-2      as char format "x(130)" no-undo.
def var c-linha-3      as char format "x(130)" no-undo.
def var c-linha-4      as char format "x(130)" no-undo.
def var c-linha-5      as char format "x(130)" no-undo.
def var c-linha-6      as char format "x(130)" no-undo.
def var c-linha-7      as char format "x(130)" no-undo.
def var c-linha-8      as char format "x(130)" no-undo.
def var c-linha-9      as char format "x(130)" no-undo.
Def Var c-linha-9a     As Char Format "x(130)" No-undo.
def var c-linha-10     as char format "x(130)" no-undo.
DEF VAR w-cod-localiz  LIKE saldo-estoq.cod-localiz. 
DEF VAR c-ficha        AS INTEGER.
DEF VAR c-lote         AS CHAR.
def var i-compra       as integer no-undo.
def var i-devol        as integer no-undo.
def var h-acomp        as handle  no-undo.
DEF VAR dt-fiscal      AS DATE    NO-UNDO.
DEF VAR hr-fiscal      AS CHAR    NO-UNDO.
DEF VAR hr-fisico      AS CHAR    NO-UNDO.

/* Defini‡Æo das vari vies para tradu‡Æo */
def var c-lb-docto     as char no-undo.
def var c-lb-serie     as char no-undo.
def var c-lb-emite     as char no-undo.
def var c-lb-data      as char no-undo.
def var c-lb-tipo      as char no-undo.
def var c-lb-compra    as char no-undo.
def var c-lb-devol     as char no-undo.
def var c-lb-sel       as char no-undo.
def var c-lb-imp       as char no-undo.
def var c-lb-dest      as char no-undo.
def var c-lb-usuar     as char no-undo.
DEF VAR c-tpcontr      AS CHAR NO-UNDO.
DEF VAR c-requis       AS CHAR NO-UNDO.
DEF VAR d-entrega      AS DATE  FORMAT "99/99/9999".
DEF VAR c-emitente     AS CHAR.

{utp/ut-glob.i}
{include/cp-seg-estab.i}

DEFINE VARIABLE excelappl AS COM-HANDLE.

{include/i-rpcab.i}

run utp/ut-acomp.p persistent set h-acomp.
run pi-inicializar in h-acomp (input "EmissÆo de Fichas para Contagem").

create tt-param.
raw-transfer raw-param to tt-param.

find first param-global no-lock no-error.
assign c-empresa  = param-global.grupo
       c-programa = "ESRE0905B"
       c-versao   = "12.1.19"
       c-revisao  = "000"

/*Tipo nota*/

       i-compra   = 1
       i-devol    = 2.

{utp/ut-liter.i Listagem_de_Fichas_Contagem * r}
assign c-titulo-relat = trim(return-value).
{utp/ut-liter.i Recebimento * r}
assign c-sistema = trim(return-value).

{include/i-rpout.i}

OUTPUT STREAM str-rp TO VALUE ("c:\temp\listaFichaContagem.csv") CONVERT TARGET "iso8859-1".

PUT STREAM str-rp
    "Estab"        ";" 
    "Documento"    ";"
    "S‚rie"        ";"
    "Emitente"     ";"
    "Cod Item"     ";"
    "Item"         ";"
    "Un"           ";"
    "Fm"           ";"
    "Localiz"      ";"
    "Dep"          ";"
    "Requis"       ";"
    "Ordem"        ";"
    "Dt Entrega"   ";"
    "Quantidade"   ";"
    "Dt Trans   Rec Fisico" ";"
    "Dt Atualiz Rec Fisico" ";"
    "Hr Movimen Rec Fisico" ";"
    "Dt Atualiz Fisc"       ";"
    "Hora Atualiza Fisc"    ";"
    SKIP.

FOR EACH  estabelec NO-LOCK
    WHERE estabelec.ep-codigo    = i-ep-codigo-usuario
      AND estabelec.cod-estabel >= tt-param.estab-ini
      AND estabelec.cod-estabel <= tt-param.estab-fim.

    for each  doc-fisico
        where doc-fisico.cod-estabel   = estabelec.cod-estabel
        AND   doc-fisico.nro-docto    >= tt-param.c-docto-ini
        and   doc-fisico.nro-docto    <= tt-param.c-docto-fim
        and   doc-fisico.serie        >= tt-param.c-serie-ini
        and   doc-fisico.serie        <= tt-param.c-serie-fim
        and   doc-fisico.cod-emitente >= tt-param.i-emitente-ini
        and   doc-fisico.cod-emitente <= tt-param.i-emitente-fim
        and   doc-fisico.dt-trans     >= tt-param.da-trans-ini
        and   doc-fisico.dt-trans     <= tt-param.da-trans-fim
        break BY doc-fisico.dt-trans
              by doc-fisico.nro-docto
              by doc-fisico.serie:
    
        for each  it-doc-fisico
            where it-doc-fisico.nro-docto    = doc-fisico.nro-docto
            and   it-doc-fisico.serie-docto  = doc-fisico.serie
            and   it-doc-fisico.cod-emitente = doc-fisico.cod-emitente
            by    it-doc-fisico.sequencia:
            find Item 
            where item.it-codigo = it-doc-fisico.it-codigo no-lock no-error.
            if  not avail item then next.
            FIND ordem-compra 
            WHERE ordem-compra.numero-ordem = it-doc-fisico.numero-ordem NO-LOCK NO-ERROR.
            IF AVAIL ordem-compra THEN ASSIGN c-requis = ordem-compra.requisitante.
            ELSE c-requis = "".
            FIND FIRST prazo-compra WHERE prazo-compra.numero-ordem = it-doc-fisico.numero-ordem AND
                                          prazo-compra.parcela      = it-doc-fisico.parcela NO-ERROR.
            IF AVAIL prazo-compra THEN ASSIGN d-entrega = prazo-compra.data-entrega.
            ELSE ASSIGN d-entrega = ?.
            FIND FIRST emitente WHERE emitente.cod-emitente = it-doc-fisico.cod-emitente NO-ERROR.
            IF AVAIL emitente THEN c-emitente = emitente.nome-abrev.
            ELSE ASSIGN c-emitente = "".
            FIND LAST saldo-estoq WHERE saldo-estoq.it-codigo = it-doc-fisico.it-codigo NO-ERROR.
            IF AVAIL saldo-estoq THEN ASSIGN w-cod-localiz = saldo-estoq.cod-localiz.
            ELSE w-cod-localiz = "".
            IF ITEM.loc-unica = YES THEN w-cod-localiz = ITEM.cod-localiz.
            run pi-acompanhar in h-acomp (input item.it-codigo).
            assign c-tipo-nota = {ininc/i01in089.i 04 doc-fisico.tipo-nota}
                   c-ficha = 0
                   c-lote  = "".
            FOR EACH  rat-lote NO-LOCK
                WHERE rat-lote.serie-docto  = it-doc-fisico.serie-docto  AND
                      rat-lote.nro-docto    = it-doc-fisico.nro-docto    AND
                      rat-lote.cod-emitente = it-doc-fisico.cod-emitente AND
                      rat-lote.sequencia    = it-doc-fisico.sequencia.
                ASSIGN c-lote = IF AVAIL rat-lote THEN rat-lote.lote ELSE "".

                FIND FIRST ficha-cq 
                     WHERE ficha-cq.serie-docto  = it-doc-fisico.serie-docto  AND
                           ficha-cq.nro-docto    = it-doc-fisico.nro-docto    AND
                           ficha-cq.cod-emitente = it-doc-fisico.cod-emitente AND
                           ficha-cq.it-codigo    = it-doc-fisico.it-codigo    AND
                           ficha-cq.lote         = it-doc-fisico.lote NO-ERROR.
                    
                /*ASSIGN c-ficha = IF AVAIL ficha-cq THEN int(ficha-cq.nr-ficha) ELSE c-ficha = 0.*/
            
            ASSIGN dt-fiscal = ?
                   hr-fiscal = "".
            FIND FIRST docum-est OF doc-fisico NO-LOCK NO-ERROR.
            IF AVAIL docum-est THEN ASSIGN dt-fiscal = docum-est.dt-atualiz
                                           hr-fiscal = docum-est.hr-atualiz.
            ELSE ASSIGN dt-fiscal = ? 
                        hr-fiscal = "".

            ASSIGN hr-fisico = "".

            FIND FIRST movto-estoq NO-LOCK
                 WHERE movto-estoq.nro-docto    = it-doc-fisico.nro-docto
                   AND movto-estoq.serie-docto  = it-doc-fisico.serie-docto
                   AND movto-estoq.cod-emitente = it-doc-fisico.cod-emitente
                   AND movto-estoq.it-codigo    = it-doc-fisico.it-codigo NO-ERROR.

            IF AVAIL movto-estoq THEN ASSIGN hr-fisico = movto-estoq.hr-trans. ELSE ASSIGN hr-fisico = "".
            
            /*Carregando dados no excel*/
            PUT STREAM str-rp
                doc-fisico.cod-estabel     ";"
                doc-fisico.nro-docto       ";"
                doc-fisico.serie-docto     ";"
                emitente.nome-abrev        ";"
                it-doc-fisico.it-codigo    ";"
                ITEM.desc-item             ";"
                ITEM.un                    ";"
                ITEM.fm-codigo             ";"
                rat-lote.cod-localiz       ";"
                rat-lote.cod-depos         ";"
                ordem-compra.nr-requisicao ";"
                ordem-compra.numero-ordem  ";"
                prazo-compra.data-entrega  ";"
                rat-lote.quantidade        ";"
                doc-fisico.dt-trans        ";"
                doc-fisico.dt-atualiz      ";"
                hr-fisico                  ";"
                dt-fiscal                  ";" 
                hr-fiscal                  
                SKIP.       
            END.
        end.
    end.
END.
run pi-finalizar in h-acomp.

{include/i-rpclo.i}

OS-COMMAND NO-WAIT "c:\temp\listaFichaContagem.csv".

return "OK".


