/********************************************************************************
** Copyright DATASUL S.A. (1997)
** Todos os Direitos Reservados.
**
** Este fonte e de propriedade exclusiva da DATASUL, sua reproducao
** parcial ou total por qualquer meio, so podera ser feita mediante
** autorizacao expressa.
*******************************************************************************/
{include/i-prgvrs.i ESRE0905RP 2.00.00.006}  /*** 010006 ***/
/*****************************************************************************
**       PROGRAMA: ESRE0905RP.P
**       DATA....: Julho/1997
**       AUTOR...: DATASUL DESENVOLVIMENTO DE SISTEMAS S.A.
**       OBJETIVO: Emissao de Fichas para Contagem Recebimento Fiscal.
**       VERSAO..: 1.000.000 - Renato Idio Passos.
**       Altera‡Æo:(Nunes) - Refazer Lay-out da Ficha.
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
{utp/ut-glob.i}
{include/cp-seg-estab.i}

def var c-traco        as char format "x(70)" no-undo extent 12.
def var c-descricao    as char format "x(400)" no-undo init "".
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
Def Var c-linha-9a     As Char Format "x(300)" No-undo.
def var c-linha-10     as char format "x(130)" no-undo.
DEF VAR w-cod-localiz  LIKE saldo-estoq.cod-localiz. 
DEF VAR c-ficha        AS INTEGER.
DEF VAR c-lote         AS CHAR.
def var i-compra       as integer no-undo.
def var i-devol        as integer no-undo.
def var h-acomp        as handle  no-undo.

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
DEF VAR c-requis       AS CHAR FORMAT "x(12)" NO-UNDO.
DEF VAR d-entrega      AS DATE FORMAT "99/99/9999".
DEF VAR c-emitente     AS CHAR.

{utp/ut-liter.i Documento * r}
assign c-lb-docto = trim(return-value).
{utp/ut-liter.i Serie * r}
assign c-lb-serie = trim(return-value).
{utp/ut-liter.i Emitente * r}
assign c-lb-emite = trim(return-value).
{utp/ut-liter.i Data_Trans * r}
assign c-lb-data = trim(return-value).
{utp/ut-liter.i Tipo_Nota * r}
assign c-lb-tipo = trim(return-value).
{utp/ut-liter.i Compra * r}
assign c-lb-compra = trim(return-value).
{utp/ut-liter.i Devolucao * r}
assign c-lb-devol = trim(return-value).
{utp/ut-liter.i SELECAO * r}
assign c-lb-sel = trim(return-value).
{utp/ut-liter.i IMPRESSAO * r}
assign c-lb-imp = trim(return-value).
{utp/ut-liter.i Destino * r}
assign c-lb-dest = trim(return-value).
{utp/ut-liter.i Usuario * r}
assign c-lb-usuar = trim(return-value).

{include/i-rpcab.i}

run utp/ut-acomp.p persistent set h-acomp.
run pi-inicializar in h-acomp (input "EmissÆo de Fichas para Contagem").

create tt-param.
raw-transfer raw-param to tt-param.

find first param-global no-lock no-error.
assign c-empresa  = param-global.grupo
       c-programa = "ESRE/0905"
       c-versao   = "1.00"
       c-revisao  = "000"
       c-traco    = "----------------------------------------------------------------------"
       i-compra   = 1
       i-devol    = 2.

{utp/ut-liter.i EmissÆo_de_Fichas_para_Contagem * r}
assign c-titulo-relat = trim(return-value).
{utp/ut-liter.i Recebimento * r}
assign c-sistema = trim(return-value).

{include/i-rpout.i}

view frame f-cabec.
view frame f-rodape.

FOR EACH  estabelec NO-LOCK
    WHERE estabelec.ep-codigo    = i-ep-codigo-usuario
      AND estabelec.cod-estabel >= tt-param.estab-ini
      AND estabelec.cod-estabel <= tt-param.estab-fim.

    for EACH  docum-est
        where docum-est.nro-docto    >= tt-param.c-docto-ini
        and   docum-est.nro-docto    <= tt-param.c-docto-fim
        and   docum-est.serie-docto  >= tt-param.c-serie-ini
        and   docum-est.serie-docto  <= tt-param.c-serie-fim
        and   docum-est.cod-emitente >= tt-param.i-emitente-ini
        and   docum-est.cod-emitente <= tt-param.i-emitente-fim
        and   docum-est.dt-trans     >= tt-param.da-trans-ini
        and   docum-est.dt-trans     <= tt-param.da-trans-fim
        AND   docum-est.cod-estabel   = estabelec.cod-estabel
        /****** por Nunes 
        and  (   (doc-fisico.tipo-nota    = i-compra and tt-param.l-compra)
              or (doc-fisico.tipo-nota    = i-devol  and tt-param.l-devolucao)) *****/
        break by docum-est.nro-docto
              by docum-est.serie-docto:
    
        for each item-doc-est
            where item-doc-est.nro-docto    = docum-est.nro-docto
            and   item-doc-est.serie-docto  = docum-est.serie-docto
            and   item-doc-est.cod-emitente = docum-est.cod-emitente
            by item-doc-est.sequencia:
            find Item where item.it-codigo = item-doc-est.it-codigo no-lock no-error.
            if  not avail item then next.
            FIND ordem-compra WHERE ordem-compra.numero-ordem = item-doc-est.numero-ordem NO-LOCK NO-ERROR.
            IF AVAIL ordem-compra THEN ASSIGN c-requis = ordem-compra.requisitante.
            ELSE c-requis = "".
            FIND FIRST prazo-compra WHERE prazo-compra.numero-ordem = item-doc-est.numero-ordem AND
                                          prazo-compra.parcela      = item-doc-est.parcela NO-ERROR.
            IF AVAIL prazo-compra THEN ASSIGN d-entrega = prazo-compra.data-entrega.
            ELSE ASSIGN d-entrega = ?.
            FIND FIRST emitente WHERE emitente.cod-emitente = item-doc-est.cod-emitente NO-ERROR.
            IF AVAIL emitente THEN c-emitente = emitente.nome-abrev.
            ELSE ASSIGN c-emitente = "".
            FIND LAST saldo-estoq WHERE saldo-estoq.it-codigo = item-doc-est.it-codigo NO-ERROR.
            IF AVAIL saldo-estoq THEN ASSIGN w-cod-localiz = saldo-estoq.cod-localiz.
            ELSE w-cod-localiz = "".
            IF ITEM.loc-unica = YES THEN w-cod-localiz = ITEM.cod-localiz.
            run pi-acompanhar in h-acomp (input item.it-codigo).
            assign c-tipo-nota = {ininc/i01in089.i 04 docum-est.tipo-nota}
                   c-ficha = 0
                   c-lote  = "".
            FIND FIRST rat-lote WHERE rat-lote.serie-docto  = item-doc-est.serie-docto AND
                                      rat-lote.nro-docto    = item-doc-est.nro-docto AND
                                      rat-lote.cod-emitente = item-doc-est.cod-emitente AND
                                      rat-lote.sequencia    = item-doc-est.sequencia NO-ERROR.
            ASSIGN c-lote = IF AVAIL rat-lote THEN rat-lote.lote ELSE "".
            FOR EACH ficha-cq WHERE    /** by Nunes ***/
                     ficha-cq.serie-docto  = item-doc-est.serie-docto  AND
                     ficha-cq.nro-docto    = item-doc-est.nro-docto    AND
                     ficha-cq.cod-emitente = item-doc-est.cod-emitente AND
                     ficha-cq.it-codigo    = item-doc-est.it-codigo:
                ASSIGN c-ficha = ficha-cq.nr-ficha.
            END.
            IF c-requis <> "" THEN DO:
                FIND FIRST usuar_mestre NO-LOCK
                     WHERE usuar_mestre.cod_usuar = c-requis NO-ERROR.
                IF AVAIL usuar_mestre THEN ASSIGN c-requis = usuar_mestre.nom_usuario.
            END.
            {rep/esre0905.i}
        end.
    end.
END.

run pi-finalizar in h-acomp.

{include/i-rpclo.i}

return "OK".

