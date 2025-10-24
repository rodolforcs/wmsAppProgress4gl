{utp/ut-glob.i}
DEFINE VARIABLE v-row-parent AS ROWID.
DEFINE VARIABLE c-arquivo AS CHAR NO-UNDO.
define new global shared variable i-num-ped-exec-rpw as INTEGER NO-UNDO.

def var l-ok               as logical no-undo.
def var c-arq-digita       as char    no-undo.
def var c-terminal         as char    no-undo.
def var c-rtf              as char    no-undo.
def var c-modelo-default   as char    no-undo.

def var raw-param as raw no-undo.

define temp-table tt-param no-undo
    field destino            as integer
    field arquivo            as char
    field usuario            as char
    field data-exec          as date
    field hora-exec          as integer
    field classifica         as integer
    field c-cod-estabel-ini  as char
    field c-cod-estabel-fim  as char
    field i-cod-emitente-ini as integer
    field i-cod-emitente-fim as integer
    field c-nro-docto-ini    as char
    field c-nro-docto-fim    as char
    field c-serie-docto-ini  as char
    field c-serie-docto-fim  as char
    field i-tipo-nota-ini    as int
    field i-tipo-nota-fim    as int
    field da-dt-trans-ini    as date
    field da-dt-trans-fim    as date.

define temp-table tt-digita no-undo
    field r-doc-fisico        as rowid.

define temp-table tt-raw-digita no-undo
    field raw-digita as raw.

def var r-rowid as rowid no-undo.   

FIND FIRST doc-fisico NO-LOCK 
     WHERE doc-fisico.cod-estabel = "202"
       AND doc-fisico.nro-docto   = "1678757"
       AND doc-fisico.serie-docto = "1"
       AND doc-fisico.cod-emitente = 10884 NO-ERROR.
       
       ASSIGN v-row-parent = ROWID(doc-fisico).
       
       
ASSIGN i-num-ped-exec-rpw = 200.
       
RUN pi-atualiza-documento.

PROCEDURE pi-atualiza-documento :
/*------------------------------------------------------------------------------
  Purpose:     
  Parameters:  <none>
  Notes:       
------------------------------------------------------------------------------*/

    def buffer b-docto for doc-fisico.
    def var h-prog      as handle no-undo.
/*    def var c-key-value as char   no-undo.*/

    find doc-fisico where 
        rowid(doc-fisico) = v-row-parent 
        no-lock no-error.
    find param-re where 
        param-re.usuario = c-seg-usuario 
        no-lock no-error.

    find FIRST tt-digita no-error.
    find first tt-param  no-error.
    if  avail tt-digita then 
        delete tt-digita.
    if  avail tt-param then 
        delete tt-param.

    if  available doc-fisico then do:
        create tt-param.
        assign tt-param.usuario   = c-seg-usuario
               tt-param.destino   = 2
               tt-param.data-exec = today
               tt-param.hora-exec = TIME               
               tt-param.arquivo   = "temp/"
                                    + "RE2005":U
                                    + ".txt":U.
        for each tt-raw-digita:
            delete tt-raw-digita.
        end.

        create tt-digita.
        assign tt-digita.r-doc-fisico = rowid(doc-fisico).

        raw-transfer tt-param  to raw-param.

        for each tt-digita:
            create tt-raw-digita.
            raw-transfer tt-digita to tt-raw-digita.raw-digita.
        end.    
        
        run rep/re2005rp.p (input raw-param, 
                            input table tt-raw-digita).  
                            
        SESSION:SET-WAIT-STATE("":U).
        
        /*
        if session:set-wait-state("GENERAL":U) then .

        run rep/re2005rp.p (input raw-param, input table tt-raw-digita).                                        
        */        

    end.

END PROCEDURE.

PROCEDURE WinExec EXTERNAL "kernel32.dll":
  DEF INPUT  PARAM prg_name                          AS CHARACTER.
  DEF INPUT  PARAM prg_style                         AS SHORT.
END PROCEDURE.
