BLOCK-LEVE ON ERROR UNDO,THROW.

{utp/ut-glob.i}
{utils/gerarEtagDinamico.i}
{rep/include/recebimento.i}

DEFINE TEMP-TABLE tt-param 
    FIELD cod-estabel  LIKE doc-fisico.cod-estabel
    FIELD nro-docto    LIKE doc-fisico.nro-docto
    FIELD serie-docto  LIKE doc-fisico.serie-docto
    FIELD cod-emitente LIKE doc-fisico.cod-emitente.

DEFINE VARIABLE cHashString AS CHARACTER NO-UNDO.
DEFINE VARIABLE cItemFields AS CHARACTER NO-UNDO.

PROCEDURE pi-iniciar-recebimento:

    EMPTY TEMP-TABLE tt-doc-fisico.
    EMPTY TEMP-TABLE tt-it-doc-fisico.
    EMPTY TEMP-TABLE tt-rat-lote.
    
    DEFINE INPUT  PARAMETER TABLE FOR tt-param.
    DEFINE OUTPUT PARAMETER TABLE FOR tt-doc-fisico.
    DEFINE OUTPUT PARAMETER TABLE FOR tt-it-doc-fisico.
    DEFINE OUTPUT PARAMETER TABLE FOR tt-rat-lote.
    DEFINE OUTPUT PARAMETER pErro AS CHARACTER FORMAT "x(300)" NO-UNDO.   
        
    ASSIGN pErro  = "".
    
    FIND FIRST tt-param NO-LOCK NO-ERROR.
    
    IF NOT CAN-FIND(FIRST tt-param NO-LOCK) THEN
    DO:
        ASSIGN pErro = "Registro tt-param n∆o encontrado.".        
    END.
    
    FIND FIRST doc-fisico NO-LOCK
         WHERE doc-fisico.cod-estabel  = tt-param.cod-estabel
           AND doc-fisico.cod-emitente = tt-param.cod-emitente
           AND doc-fisico.nro-docto    = tt-param.nro-docto
           AND doc-fisico.serie-docto  = tt-param.serie-docto NO-ERROR.
    IF NOT AVAIL doc-fisico THEN
    DO:
        ASSIGN pErro = "Documento selecionado n∆o encontrado no ERP".        
    END.
    
    FIND FIRST emitente NO-LOCK
         WHERE emitente.cod-emitente = doc-fisico.cod-emitente NO-ERROR.
    
    IF doc-fisico.situacao <> 1 THEN 
        ASSIGN pErro = "Situaá∆o atual do documento n∆o permite conferància. Consulte a situaá∆o do documento.".
        
    IF pErro = "" THEN
    DO:
        IF NOT CAN-FIND(FIRST cp-doc-fisico NO-LOCK
                        WHERE cp-doc-fisico.cod-estabel  = doc-fisico.cod-estabel
                          AND cp-doc-fisico.cod-emitente = doc-fisico.cod-emitente
                          AND cp-doc-fisico.nro-docto    = doc-fisico.nro-docto
                          AND cp-doc-fisico.serie-docto  = doc-fisico.serie-docto) THEN        
            RUN pi-cria-documento.    
        ELSE
            RUN pi-carrega-documento.
    END.
    
    RETURN "OK".
    
    CATCH e AS Progress.Lang.Error:
        ASSIGN pErro = "Erro ao iniciar conferància: " + e:GetMessage(1).
        RETURN "ERROR".
    END CATCH.
    
END PROCEDURE.

PROCEDURE pi-cria-documento:

    ASSIGN cItemFields = ""
           cHashString = "".

    DO TRANSACTION ON ERROR UNDO, LEAVE:
    
        CREATE cp-doc-fisico.
        BUFFER-COPY doc-fisico TO cp-doc-fisico.
        ASSIGN cp-doc-fisico.dt-inicio-conf = TODAY
               cp-doc-fisico.usuario-conf   = c-seg-usuario
               cp-doc-fisico.status-atual   = "Em Conferància"
               cp-doc-fisico.dt-ult-sinc    = TODAY
               cp-doc-fisico.nome-abrev     = IF AVAIL emitente THEN emitente.nome-abrev ELSE "".
               
        CREATE tt-doc-fisico.
        BUFFER-COPY cp-doc-fisico TO tt-doc-fisico.         
        
        FOR EACH  it-doc-fisico NO-LOCK
            WHERE it-doc-fisico.nro-docto    = doc-fisico.nro-docto
              AND it-doc-fisico.serie-docto  = doc-fisico.serie-docto
              AND it-doc-fisico.cod-emitente = doc-fisico.cod-emitente,
           FIRST ITEM NO-LOCK
           WHERE ITEM.it-codigo = it-doc-fisico.it-codigo
              BY it-doc-fisico.sequencia:
               
            ASSIGN cItemFields = "nro-docto,serie-docto,cod-emitente,sequencia,quant-conf".               
            ASSIGN cHashString = gerarEtagDinamico(INPUT BUFFER it-doc-fisico:HANDLE,
                                                   INPUT cItemFields,
                                                   INPUT "MD5").             
                                                   
            IF NOT CAN-FIND(FIRST cp-it-doc-fisico NO-LOCK
                            WHERE cp-it-doc-fisico.nro-docto    = it-doc-fisico.nro-docto
                              AND cp-it-doc-fisico.cod-emitente = it-doc-fisico.cod-emitente
                              AND cp-it-doc-fisico.serie-docto  = it-doc-fisico.serie-docto
                              AND cp-it-doc-fisico.sequencia    = it-doc-fisico.sequencia) THEN
            DO:
                CREATE cp-it-doc-fisico.
                BUFFER-COPY it-doc-fisico EXCEPT log-1 log-2 dec-1 dec-2 TO cp-it-doc-fisico.
                ASSIGN cp-it-doc-fisico.versao            = 1
                       cp-it-doc-fisico.data-ult-alt      = TODAY
                       cp-it-doc-fisico.usuario-ult-alter = c-seg-usuario.                       
                CREATE tt-it-doc-fisico.
                BUFFER-COPY cp-it-doc-fisico TO tt-it-doc-fisico.
                ASSIGN tt-it-doc-fisico.desc-item         = ITEM.desc-item.
            END.
            
            FOR EACH rat-lote NO-LOCK
                WHERE rat-lote.nro-docto    = it-doc-fisico.nro-docto
                  AND rat-lote.serie-docto  = it-doc-fisico.serie-docto
                  AND rat-lote.cod-emitente = it-doc-fisico.cod-emitente
                  AND rat-lote.sequencia    = it-doc-fisico.sequencia.                  
                  
                  IF NOT CAN-FIND(FIRST cp-rat-lote NO-LOCK
                                  WHERE cp-rat-lote.nro-docto    = rat-lote.nro-docto
                                    AND cp-rat-lote.cod-emitente = rat-lote.cod-emitente
                                    AND cp-rat-lote.serie-docto  = rat-lote.serie-docto
                                    AND cp-rat-lote.sequencia    = rat-lote.sequencia
                                    AND cp-rat-lote.lote         = rat-lote.lote
                                    AND cp-rat-lote.cod-depos    = rat-lote.cod-depos
                                    AND cp-rat-lote.cod-localiz  = rat-lote.cod-localiz) THEN
                  DO:
                      CREATE cp-rat-lote.
                      BUFFER-COPY rat-lote TO cp-rat-lote.
                      ASSIGN cp-rat-lote.versao       = 1
                             cp-rat-lote.dt-ult-alter = TODAY.
                      CREATE tt-rat-lote.
                      BUFFER-COPY cp-rat-lote TO tt-rat-lote.
                  END.        
            END.            
            ASSIGN 
                cp-it-doc-fisico.hash-state = cHashString
                tt-it-doc-fisico.hash-state = cp-it-doc-fisico.hash-state.
        END.
    END.    
    FINALLY:
        RELEASE cp-it-doc-fisico NO-ERROR.
        RELEASE cp-rat-lote      NO-ERROR.
    END FINALLY.

END PROCEDURE.

PROCEDURE pi-carrega-documento.

    DEFINE BUFFER bf-cp-it-doc-fisico FOR cp-it-doc-fisico.
    
    ASSIGN cItemFields = ""
           cHashString = "".

    DO TRANSACTION ON ERROR UNDO, LEAVE:
    
        FIND FIRST cp-doc-fisico NO-LOCK
             WHERE cp-doc-fisico.cod-estabel  = doc-fisico.cod-estabel
               AND cp-doc-fisico.cod-emitente = doc-fisico.cod-emitente
               AND cp-doc-fisico.nro-docto    = doc-fisico.nro-docto
               AND cp-doc-fisico.serie-docto  = doc-fisico.serie-docto NO-ERROR.
               
        CREATE tt-doc-fisico.
        BUFFER-COPY cp-doc-fisico TO tt-doc-fisico.
        
        FOR EACH cp-it-doc-fisico NO-LOCK
            WHERE cp-it-doc-fisico.nro-docto    = doc-fisico.nro-docto
              AND cp-it-doc-fisico.serie-docto  = doc-fisico.serie-docto
              AND cp-it-doc-fisico.cod-emitente = doc-fisico.cod-emitente,
              FIRST ITEM NO-LOCK
              WHERE cp-it-doc-fisico.it-codigo = ITEM.it-codigo
               BY cp-it-doc-fisico.sequencia:      
               
            FIND FIRST it-doc-fisico NO-LOCK
                 WHERE it-doc-fisico.nro-docto    = cp-it-doc-fisico.nro-docto
                   AND it-doc-fisico.serie-docto  = cp-it-doc-fisico.serie-docto
                   AND it-doc-fisico.cod-emitente = cp-it-doc-fisico.cod-emitente
                   AND it-doc-fisico.sequencia    = cp-it-doc-fisico.sequencia NO-ERROR.
                   
            ASSIGN cItemFields = "nro-docto,serie-docto,cod-emitente,sequencia,quant-conf".               
            ASSIGN cHashString = gerarEtagDinamico(INPUT BUFFER it-doc-fisico:HANDLE,
                                                   INPUT cItemFields,
                                                   INPUT "MD5").
                                                   
            // Se dados do ERP estiver diferente da ultima atualizaá∆o do WMS APP - atualizar dados com as mudanáas do ERP                                                   
            IF cHashString <> cp-it-doc-fisico.hash-state THEN
            DO:
                FIND FIRST bf-cp-it-doc-fisico EXCLUSIVE-LOCK
                     WHERE bf-cp-it-doc-fisico.nro-docto    = it-doc-fisico.nro-docto
                       AND bf-cp-it-doc-fisico.serie-docto  = it-doc-fisico.serie-docto
                       AND bf-cp-it-doc-fisico.cod-emitente = it-doc-fisico.cod-emitente
                       AND bf-cp-it-doc-fisico.sequencia    = it-doc-fisico.sequencia NO-ERROR.
                       
                ASSIGN bf-cp-it-doc-fisico.hash-state     = cHashString
                       bf-cp-it-doc-fisico.qtde-conferida = it-doc-fisico.quant-conf.
                       
                CREATE tt-it-doc-fisico.
                BUFFER-COPY bf-cp-it-doc-fisico TO tt-it-doc-fisico.
                ASSIGN tt-it-doc-fisico.desc-item = ITEM.desc-item.                       
                
                FOR EACH cp-rat-lote NO-LOCK
                    WHERE cp-rat-lote.nro-docto    = bf-cp-it-doc-fisico.nro-docto
                      AND cp-rat-lote.serie-docto  = bf-cp-it-doc-fisico.serie-docto
                      AND cp-rat-lote.cod-emitente = bf-cp-it-doc-fisico.cod-emitente
                      AND cp-rat-lote.sequencia    = bf-cp-it-doc-fisico.sequencia.                  
                      
                    CREATE tt-rat-lote.
                    BUFFER-COPY cp-rat-lote TO tt-rat-lote.
                END.                                           
            END.
            ELSE DO:               
                CREATE tt-it-doc-fisico.
                BUFFER-COPY cp-it-doc-fisico TO tt-it-doc-fisico.
                ASSIGN tt-it-doc-fisico.desc-item = ITEM.desc-item.                                            
                
                FOR EACH cp-rat-lote NO-LOCK
                    WHERE cp-rat-lote.nro-docto    = cp-it-doc-fisico.nro-docto
                      AND cp-rat-lote.serie-docto  = cp-it-doc-fisico.serie-docto
                      AND cp-rat-lote.cod-emitente = cp-it-doc-fisico.cod-emitente
                      AND cp-rat-lote.sequencia    = cp-it-doc-fisico.sequencia.                  
                      
                    CREATE tt-rat-lote.
                    BUFFER-COPY cp-rat-lote TO tt-rat-lote.
                END.                    
            END.
        END.
    END.
    FINALLY:
        RELEASE bf-cp-it-doc-fisico NO-ERROR.        
    END FINALLY.
END PROCEDURE.
