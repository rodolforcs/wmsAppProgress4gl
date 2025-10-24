
BLOCK-LEVE ON ERROR UNDO,THROW.

/*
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
*/

DEFINE TEMP-TABLE tt-doc-fisico NO-UNDO LIKE cp-doc-fisico.
    
PROCEDURE pi-busca-doctos-fisicos:
    DEFINE INPUT PARAMETER pCodEstab AS CHARACTER NO-UNDO.
    DEFINE OUTPUT PARAMETER TABLE FOR tt-doc-fisico.
    DEFINE OUTPUT PARAMETER pErro AS CHARACTER FORMAT "x(300)" NO-UNDO.
    
    ASSIGN pErro  = "".           
    
    FIND FIRST estabelec NO-LOCK
         WHERE estabelec.cod-estabel = pCodEstab NO-ERROR.
    IF NOT AVAIL estabelec THEN
    DO:
        ASSIGN pErro = "Estabelecimento inv lido.".
    END.
    
    IF pErro = "" THEN
    DO:
        FOR EACH doc-fisico NO-LOCK
            WHERE doc-fisico.cod-estabel = pCodEstab
              AND doc-fisico.situacao = 1,
              FIRST emitente NO-LOCK
              WHERE emitente.cod-emitente = doc-fisico.cod-emitente.              
              IF NOT CAN-FIND(FIRST tt-doc-fisico NO-LOCK
                              WHERE tt-doc-fisico.cod-estabel  = doc-fisico.cod-estabel
                                AND tt-doc-fisico.cod-emitente = doc-fisico.cod-emitente
                                AND tt-doc-fisico.nro-docto    = doc-fisico.nro-docto
                                AND tt-doc-fisico.serie-docto  = doc-fisico.serie-docto) THEN
              DO:                   
                  FIND FIRST cp-doc-fisico NO-LOCK
                       WHERE cp-doc-fisico.cod-estabel  = doc-fisico.cod-estabel
                         AND cp-doc-fisico.cod-emitente = doc-fisico.cod-emitente
                         AND cp-doc-fisico.nro-docto    = doc-fisico.nro-docto
                         AND cp-doc-fisico.serie-docto  = doc-fisico.serie-docto NO-ERROR.
                         
                  CREATE tt-doc-fisico.
                  BUFFER-COPY doc-fisico TO tt-doc-fisico.                  
                  ASSIGN tt-doc-fisico.nome-abrev   = emitente.nome-abrev
                         tt-doc-fisico.status-atual = IF AVAIL cp-doc-fisico THEN cp-doc-fisico.status-atual ELSE "".
                  
              END.                   
        END.        
    END.
    
END PROCEDURE.

RETURN "OK".
