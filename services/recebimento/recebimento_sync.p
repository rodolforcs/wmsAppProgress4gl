/*-------------------------------------------------------------------------
   Arquivo: recebimento_sync.p
   Prop¢sito: Sincroniza alteraá‰es de um item (salva na tabela cp-it-doc-fisico)
   
   Fluxo:
   1. Recebe item com vers∆o atual
   2. Verifica se vers∆o bate (controle de conflito)
   3. Salva item e rateios
   4. Incrementa vers∆o
   5. Retorna item atualizado
--------------------------------------------------------------------------*/
BLOCK-LEVE ON ERROR UNDO,THROW.

{utp/ut-glob.i}
{rep/include/recebimento.i}
{utils/gerarEtagDinamico.i}

PROCEDURE pi-validarVersoes:

    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-doc-fisico.
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-it-doc-fisico.
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-rat-lote.
    DEFINE OUTPUT PARAMETER pErro     AS CHAR NO-UNDO.
    DEFINE OUTPUT PARAMETER pErroType AS CHAR NO-UNDO.
    DEFINE OUTPUT PARAMETER pConflito AS LOGICAL NO-UNDO.
    
    DEFINE VARIABLE cHashString AS CHARACTER NO-UNDO.
    DEFINE VARIABLE cItemFields AS CHARACTER NO-UNDO.
    
    FIND FIRST tt-doc-fisico NO-LOCK NO-ERROR.
    IF NOT AVAIL tt-doc-fisico THEN DO:
        ASSIGN pErro = "Documento n∆o encontrado em pi-validarVersoes"
               pErroType = "NOT_FOUND".
               UNDO, THROW NEW PROGRESS.Lang.AppError(pErro,0).        
    END.
    
    FOR EACH tt-it-doc-fisico NO-LOCK:
        FIND FIRST cp-it-doc-fisico NO-LOCK
             WHERE cp-it-doc-fisico.nro-docto    = tt-it-doc-fisico.nro-docto
               AND cp-it-doc-fisico.cod-emitente = tt-it-doc-fisico.cod-emitente
               AND cp-it-doc-fisico.serie-docto  = tt-it-doc-fisico.serie-docto
               AND cp-it-doc-fisico.sequencia    = tt-it-doc-fisico.sequencia NO-ERROR.
        IF NOT AVAIL cp-it-doc-fisico THEN NEXT.
        
        // Valida se hash (estado do item no banco de dados permanece igual a mem¢ria do app - )
        // Se divergente atualiza dados da tabela genÇrica e retorna os dados             
        FIND FIRST it-doc-fisico NO-LOCK
             WHERE it-doc-fisico.nro-docto    = cp-it-doc-fisico.nro-docto
               AND it-doc-fisico.cod-emitente = cp-it-doc-fisico.cod-emitente
               AND it-doc-fisico.serie-docto  = cp-it-doc-fisico.serie-docto
               AND it-doc-fisico.sequencia    = cp-it-doc-fisico.sequencia NO-ERROR.
        ASSIGN cItemFields = "nro-docto,serie-docto,cod-emitente,sequencia,quant-conf".
        ASSIGN cHashString = gerarEtagDinamico(INPUT BUFFER it-doc-fisico:HANDLE,
                                               INPUT cItemFields,
                                               INPUT "MD5").
                                               
        IF cp-it-doc-fisico.hash-state <> cHashString THEN
        DO:
            ASSIGN pConflito = YES.
            
            FIND CURRENT cp-it-doc-fisico EXCLUSIVE-LOCK NO-ERROR.
            IF AVAIL cp-it-doc-fisico THEN
            DO:
                ASSIGN 
                    cp-it-doc-fisico.qtde-conferida = it-doc-fisico.quant-conf
                    cp-it-doc-fisico.hash-state     = cHashString.
            END.
            
            ASSIGN 
                tt-it-doc-fisico.qtde-conferida = cp-it-doc-fisico.qtde-conferida                                
                tt-it-doc-fisico.hash-state     = cp-it-doc-fisico.hash-state
                tt-it-doc-fisico.versao         = cp-it-doc-fisico.versao.
                //tt-it-doc-fisico.alterado-local = FALSE.
                
            IF pConflito THEN
            DO:
                ASSIGN 
                    pErro     = "Item atualizado no ERP. Dados recarregados."
                    pErroType = "CONFLICT".
                UNDO, THROW NEW PROGRESS.Lang.AppError(pErro, 409).
            END.
        END.
                       
               
        IF tt-it-doc-fisico.versao <> cp-it-doc-fisico.versao THEN
        DO:
            ASSIGN 
                pConflito = YES
                pErro     = "Vers∆o atualizaá∆o divergente, atualizaá∆o n∆o dispon°vel."
                pErroType = "CONFLICT".                               
            UNDO, THROW NEW PROGRESS.Lang.AppError(pErro, 409).
        END.
        
    END.
    
    RETURN "OK".
    
END PROCEDURE.

PROCEDURE pi-atualizarItens:
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-doc-fisico.
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-it-doc-fisico.
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-rat-lote.
    DEFINE OUTPUT PARAMETER pErro     AS CHAR NO-UNDO.
    DEFINE OUTPUT PARAMETER pErroType AS CHAR NO-UNDO.
    
    DEFINE VARIABLE cItemFields       AS CHAR NO-UNDO.
    
    FIND FIRST tt-doc-fisico NO-LOCK NO-ERROR.
    IF NOT AVAIL tt-doc-fisico THEN DO:
        ASSIGN 
            pErro     = "Documento n∆o encontrado em pi-validarVersoes"
            pErroType = "NOT_FOUND".
        UNDO, THROW NEW PROGRESS.Lang.AppError(pErro, 404).
    END.
    
    FOR EACH tt-it-doc-fisico NO-LOCK:
        FIND FIRST cp-it-doc-fisico EXCLUSIVE-LOCK
             WHERE cp-it-doc-fisico.nro-docto    = tt-it-doc-fisico.nro-docto
               AND cp-it-doc-fisico.cod-emitente = tt-it-doc-fisico.cod-emitente
               AND cp-it-doc-fisico.serie-docto  = tt-it-doc-fisico.serie-docto
               AND cp-it-doc-fisico.sequencia    = tt-it-doc-fisico.sequencia NO-ERROR.
        IF NOT AVAIL cp-it-doc-fisico THEN DO:
            ASSIGN 
                pErro      = "Item - " + tt-it-doc-fisico.it-codigo + " n∆o encontrado!"
                pErroType  = "NOT_FOUND".
                UNDO, THROW NEW PROGRESS.Lang.AppError(pErro,404).            
        END.
        
        ASSIGN cp-it-doc-fisico.qtde-conferida = tt-it-doc-fisico.qtde-conferida
               cp-it-doc-fisico.versao         = cp-it-doc-fisico.versao + 1.        
               
        FIND FIRST it-doc-fisico EXCLUSIVE-LOCK OF cp-it-doc-fisico NO-ERROR.
        ASSIGN 
            it-doc-fisico.quant-conf    = cp-it-doc-fisico.qtde-conferida.
            cItemFields                 = "nro-docto,serie-docto,cod-emitente,sequencia,quant-conf".
            cp-it-doc-fisico.hash-state = gerarEtagDinamico(INPUT BUFFER it-doc-fisico:HANDLE,
                                                            INPUT cItemFields,
                                                            INPUT "MD5").       
             MESSAGE "Depois da atualizacao cp-it-doc-fisico.hash-state"
                 VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
                                           
 
    END.
    RETURN "OK".
    
END PROCEDURE.
FINALLY:
    RELEASE cp-it-doc-fisico NO-ERROR.
    RELEASE it-doc-fisico    NO-ERROR.
END FINALLY.

/*
PROCEDURE pi-sincronizar-item:

    EMPTY TEMP-TABLE tt-doc-fisico.
    EMPTY TEMP-TABLE tt-it-doc-fisico.
    EMPTY TEMP-TABLE tt-rat-lote.
        
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-doc-fisico.
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-it-doc-fisico.
    DEFINE INPUT-OUTPUT PARAMETER TABLE FOR tt-rat-lote.
    
    DEFINE OUTPUT PARAMETER pErro AS CHARACTER FORMAT "x(300)" NO-UNDO.   
        
    ASSIGN pErro  = "".
    
    FIND FIRST tt-param NO-LOCK NO-ERROR.
    
    IF NOT CAN-FIND(FIRST tt-doc-fisico NO-LOCK) THEN
    DO:
        ASSIGN pErro = "Registro tt-doc-fisico n∆o encontrado.".        
    END.
    
    FIND FIRST doc-fisico NO-LOCK
         WHERE doc-fisico.cod-estabel  = tt-doc-fisico.cod-estabel
           AND doc-fisico.cod-emitente = tt-doc-fisico.cod-emitente
           AND doc-fisico.nro-docto    = tt-doc-fisico.nro-docto
           AND doc-fisico.serie-docto  = tt-doc-fisico.serie-docto NO-ERROR.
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
            ASSIGN pErro = "Falha ao iniciar conferància. Selecione novamente o documento!".
    END.
    
    FOR EACH cp-it-doc-fisico NO-LOCK
        WHERE cp-it-doc-fisico.:
    END.
    
    RETURN "OK".
    
    CATCH e AS Progress.Lang.Error:
        ASSIGN pErro = "Erro ao iniciar conferància: " + e:GetMessage(1).
        RETURN "ERROR".
    END CATCH.
    
END PROCEDURE.

PROCEDURE pi-cria-documento:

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
                BUFFER-COPY cp-it-doc-fisico TO tt-it-doc-fisico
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
        END.
    END.

END PROCEDURE.

PROCEDURE pi-carrega-documento.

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
END PROCEDURE.
*/
