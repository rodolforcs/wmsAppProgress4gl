/****************************************************************************
PROGRAMA: ESRE0905RP.P -> EXCEL
DATA....: DEZEMBRO/2022
OBJETIVO: EMISSÇO DE FICHAS PARA CONTAGEM RECEBIMENTO FISCAL
***************************************************************************/


DEFINE TEMP-TABLE tt-param
    FIELD destino           AS INTEGER
    FIELD arquivo           AS CHAR
    FIELD data-exec         AS DATE
    FIELD hora-exec         AS INTEGER
    FIELD c-docto-ini       AS CHAR
    FIELD c-docto-fim       AS CHAR
    FIELD c-serie-ini       AS CHAR
    FIELD c-serie-fim       AS CHAR
    FIELD i-emitente-ini    AS INTEGER
    FIELD i-emitente-fim    AS INTEGER
    FIELD da-trans-ini      AS DATE
    FIELD da-trans-fim      AS DATE
    FIELD l-compra          AS LOG
    FIELD l-devolucao       AS LOG
    FIELD c-destino         AS CHAR
    FIELD estab-ini         AS CHAR
    FIELD estab-fim         AS CHAR.

DEF TEMP-TABLE tt-raw-digita
    FIELD raw-digita AS RAW.

DEF INPUT PARAMETER raw-param AS RAW NO-UNDO.
DEF INPUT PARAMETER TABLE FOR tt-raw-digita.

{include/i-rpvar.i}
{utp/ut-glob.i}
{include/cp-seg-estab.i}


DEF VAR w-cod-localiz       LIKE saldo-estoq.cod-localiz.
DEF VAR c-ficha             AS INTEGER.
DEF VAR c-lote              AS CHAR.
DEF VAR i-compra            AS INTEGER NO-UNDO.
DEF VAR i-devol             AS INTEGER NO-UNDO.


/* variaveis p/ tradu‡Æo */
DEF VAR c-tipo-nota          AS CHAR NO-UNDO.
DEF VAR c-tpcontr           AS CHAR NO-UNDO.
DEF VAR c-requis            AS CHAR FORMAT "x(12)" NO-UNDO.
DEF VAR d-entrega           AS DATE FORMAT "99/99/9999".
DEF VAR c-emitente          AS CHAR.

/*STREAMs*/
DEFINE VARIABLE h-acomp     AS HANDLE       NO-UNDO.
DEFINE VARIABLE excelAppl   AS COM-HANDLE   NO-UNDO.
DEFINE VARIABLE c-padrao    AS CHARACTER    NO-UNDO.
DEFINE VARIABLE c-arq-salva AS CHARACTER    NO-UNDO.
DEFINE VARIABLE i-auxiliar  AS INTEGER      NO-UNDO.
DEFINE VARIABLE c-range     AS CHARACTER    NO-UNDO.



RUN utp/ut-acomp.p PERSISTENT SET h-acomp.
{utp/ut-liter.i Processando *}
RUN pi-inicializar IN h-acomp (INPUT RETURN-VALUE).



/*Cria‡Æo Excel*/
IF SEARCH ("modelo/esre0905rp.xlt") <> ?
   THEN ASSIGN c-padrao = SEARCH ("modelo/esre0905rp.xlt").
   ELSE ASSIGN c-padrao = SEARCH ("modelo/esre0905rp.xlt").

CREATE "Excel.Application" excelAppl.
        excelappl:workbooks:ADD(c-padrao).
        excelappl:worksheets:ITEM(1):SELECT.
        excelappl:VISIBLE = NO.

ASSIGN c-arq-salva = "c:\temp\esre0905rp_" + c-seg-usuario + ".xls"
       i-auxiliar  = 2
    .

FIND FIRST tt-param NO-LOCK NO-ERROR.
FOR EACH estabelec  NO-LOCK
   WHERE estabelec.ep-codigo    = i-ep-codigo-usuario
     AND estabelec.cod-estabel >= tt-param.estab-ini
     AND estabelec.cod-estabel <= tt-param.estab-fim.

    FOR EACH docum-est
       WHERE docum-est.nro-docto     >= tt-param.c-docto-ini
         AND docum-est.nro-docto     <= tt-param.c-docto-fim
         AND docum-est.serie-docto   >= tt-param.c-serie-ini
         AND docum-est.serie-docto   <= tt-param.c-serie-fim
         AND docum-est.cod-emitente  >= tt-param.i-emitente-ini
         AND docum-est.cod-emitente  <= tt-param.i-emitente-fim
         AND docum-est.dt-trans      >= tt-param.da-trans-ini
         AND docum-est.dt-trans      <= tt-param.da-trans-fim
         AND docum-est.cod-estabel    = estabelec.cod-estabel
        BREAK BY docum-est.nro-docto
              BY docum-est.serie-docto:
        
        FOR EACH item-doc-est
           WHERE item-doc-est.nro-docto     = docum-est.nro-docto
             AND item-doc-est.serie-docto   = docum-est.serie-docto
             AND item-doc-est.cod-emitente  = docum-est.cod-emitente
             BY  item-doc-est.sequencia:
           FIND ITEM WHERE ITEM.it-codigo = item-doc-est.it-codigo NO-LOCK NO-ERROR.
           IF NOT AVAIL ITEM THEN NEXT.
           
           FIND ordem-compra
           WHERE ordem-compra.numero-ordem = item-doc-est.numero-ordem NO-LOCK.
           IF AVAIL ordem-compra THEN ASSIGN c-requis = ordem-compra.requisitante.
           ELSE c-requis = "".
           
           FIND FIRST prazo-compra 
                WHERE prazo-compra.numero-ordem = item-doc-est.numero-ordem 
                  AND prazo-compra.parcela      = item-doc-est.parcela NO-ERROR.
           IF AVAIL prazo-compra THEN ASSIGN d-entrega = prazo-compra.data-entrega.
           ELSE ASSIGN d-entrega = ?.

           FIND FIRST emitente
                WHERE emitente.cod-emitente = item-doc-est.cod-emitente NO-ERROR.
           IF AVAIL emitente THEN c-emitente = emitente.nome-abrev.
           ELSE ASSIGN c-emitente = "".

           FIND LAST saldo-estoq WHERE saldo-estoq.it-codigo = item-doc-est.it-codigo NO-ERROR.
           IF AVAIL  saldo-estoq THEN ASSIGN w-cod-localiz = saldo-estoq.cod-localiz.
           ELSE w-cod-localiz = "".

           IF ITEM.loc-unica = YES THEN w-cod-localiz = ITEM.cod-localiz.
           RUN pi-acompanhar IN h-acomp (INPUT ITEM.it-codigo).
           ASSIGN c-tipo-nota = {ininc/i01in089.i 04 docum-est.tipo-nota}
                  c-ficha = 0
                  c-lote  = "".

           FIND FIRST rat-lote 
                WHERE rat-lote.serie-docto  = item-doc-est.serie-docto
                  AND rat-lote.nro-docto    = item-doc-est.nro-docto
                  AND rat-lote.cod-emitente = item-doc-est.cod-emitente
                  AND rat-lote.sequencia    = item-doc-est.sequencia NO-ERROR.
           ASSIGN c-lote = IF AVAIL rat-lote THEN rat-lote.lote ELSE "".

           FOR EACH ficha-cq
              WHERE ficha-cq.serie-docto    = item-doc-est.serie-docto
                AND ficha-cq.nro-docto      = item-doc-est.nro-docto
                AND ficha-cq.cod-emitente   = item-doc-est.cod-emitente
                AND ficha-cq.it-codigo      = item-doc-est.it-codigo:
              ASSIGN c-ficha = ficha-cq.nr-ficha.
           END.
           IF c-requis <> "" THEN DO:
               FIND FIRST usuar_mestre NO-LOCK
                    WHERE usuar_mestre.cod_usuar = c-requis NO-ERROR.
               IF AVAIL usuar_mestre THEN ASSIGN c-requis = usuar_mestre.nom_usuario.
           END.
        //{rep/esre0905.i}
           ASSIGN excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Estab:"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = estabelec.cod-estabel //estab
                  i-auxiliar                                      = i-auxiliar + 1.

          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Documento:"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = /*c-nro-doc*/docum-est.nro-docto
                  excelappl:range("D" + STRING(i-auxiliar)):VALUE = "Serie:"
                  excelappl:range("E" + STRING(i-auxiliar)):VALUE = /*c-serie-doc*/docum-est.serie-docto
                  excelappl:range("G" + STRING(i-auxiliar)):VALUE = "Emitente:"
                  excelappl:range("H" + STRING(i-auxiliar)):VALUE = c-emitente
                  i-auxiliar                                      = i-auxiliar + 2.
                  
          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Tipo nota:"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = /*c-tipo-nota*/string(docum-est.tipo-nota) + " - " + c-tipo-nota 
                  excelappl:range("D" + STRING(i-auxiliar)):VALUE = "Seq:"
                  excelappl:range("E" + STRING(i-auxiliar)):VALUE = /*item-seq*/item-doc-est.sequencia        // ? 
                  i-auxiliar                                      = i-auxiliar + 1.
                 
          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Dep:"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = /*c-cod-depos*/item-doc-est.cod-depos
                  excelappl:range("D" + STRING(i-auxiliar)):VALUE = "Pedido:"
                  excelappl:range("E" + STRING(i-auxiliar)):VALUE = /*i-num-pedido*/item-doc-est.num-pedido
                  excelappl:range("G" + STRING(i-auxiliar)):VALUE = "Data Ent:"
                  excelappl:range("H" + STRING(i-auxiliar)):VALUE = d-entrega
                  i-auxiliar                                      = i-auxiliar + 1.
               
          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Localiz:"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = w-cod-localiz
                  excelappl:range("D" + STRING(i-auxiliar)):VALUE = "Lote:"
                  excelappl:range("E" + STRING(i-auxiliar)):VALUE = c-lote   
                  excelappl:range("G" + STRING(i-auxiliar)):VALUE = "Ficha:"
                  excelappl:range("H" + STRING(i-auxiliar)):VALUE = c-ficha
                  i-auxiliar                                      = i-auxiliar + 1.

          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Requis:"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = c-requis
                  excelappl:range("D" + STRING(i-auxiliar)):VALUE = "Ordem:"
                  excelappl:range("E" + STRING(i-auxiliar)):VALUE = item-doc-est.numero-ordem
                  excelappl:range("G" + STRING(i-auxiliar)):VALUE = "CC:"
                  excelappl:range("H" + STRING(i-auxiliar)):VALUE = item-doc-est.ct-codigo
                  i-auxiliar                                      = i-auxiliar + 1.

          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Item"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = /**/ITEM.it-codigo
                  excelappl:range("D" + STRING(i-auxiliar)):VALUE = "Un:"
                  excelappl:range("E" + STRING(i-auxiliar)):VALUE = /**/ITEM.un     
                  excelappl:range("G" + STRING(i-auxiliar)):VALUE = "Fm: " + ITEM.fm-codigo //
                  excelappl:range("H" + STRING(i-auxiliar)):VALUE = "TC: " + c-tpcontr
                  i-auxiliar                                      = i-auxiliar + 1.

          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Desc"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = ITEM.desc-item
                  i-auxiliar                                      = i-auxiliar + 1.
                                     
          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Quantidade"
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = ITEM.desc-item
                  i-auxiliar                                      = i-auxiliar + 1.

          ASSIGN  excelappl:range("A" + STRING(i-auxiliar)):VALUE = "Nar: "
                  excelappl:range("B" + STRING(i-auxiliar)):VALUE = item-doc-est.narrativa
                  i-auxiliar                                      = i-auxiliar + 4.
                  
        END.
    END.
END.
    
RUN pi-finalizar IN h-acomp.

excelappl:DisplayAlerts = YES.

excelappl:VISIBLE = YES.
excelappl:workbooks:ITEM(1):SaveAs(c-arq-salva,,,,,,).

RELEASE OBJECT excelappl.

RETURN "OK".
