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

PROCEDURE pi-atualiza-documento :
    
    DEFINE INPUT PARAMETER TABLE FOR tt-doc-fisico.
    
    FIND FIRST tt-doc-fisico NO-LOCK NO-ERROR.
    
    FIND FIRST doc-fisico NO-LOCK 
         WHERE doc-fisico.cod-estabel  = tt-doc-fisico.cod-estabel
           AND doc-fisico.nro-docto    = tt-doc-fisico.nro-docto
           AND doc-fisico.serie-docto  = tt-doc-fisico.serie-docto
           AND doc-fisico.cod-emitente = tt-doc-fisico.cod-emitente NO-ERROR.
           
    MESSAGE "DEBUG..."
            "--- AChei DOcumento Fisico-----" SKIP
            "Cod-estabel " tt-doc-fisico.cod-estabel
            "Nro Docto" tt-doc-fisico.nro-docto
        VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
           
    ASSIGN v-row-parent = ROWID(doc-fisico).           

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

    MESSAGE "aNTE DO IF AVAIL DOC-FISICO"
        VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
    if  available doc-fisico then do:
        MESSAGE "Depois do if avail doc-fisico"
            VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
        create tt-param.
        assign tt-param.usuario   = c-seg-usuario
               tt-param.destino   = 2
               tt-param.data-exec = today
               tt-param.hora-exec = TIME               
               tt-param.arquivo   = SESSION:TEMP-DIR 
                                    + "RE2005":U
                                    + ".txt":U.
        for each tt-raw-digita:
            delete tt-raw-digita.
        end.
        
        MESSAGE "antes do tt-digita"
            VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.

        create tt-digita.
        assign tt-digita.r-doc-fisico = rowid(doc-fisico).

        raw-transfer tt-param  to raw-param.

        for each tt-digita:
            create tt-raw-digita.
            raw-transfer tt-digita to tt-raw-digita.raw-digita.
        end.    
        
        MESSAGE "DEBUG REP/RE2005"
            VIEW-AS ALERT-BOX INFORMATION BUTTONS OK.
        
        run rep/re2005rp.p (input raw-param, 
                            input table tt-raw-digita).  
                            
        //SESSION:SET-WAIT-STATE("":U).
        
    end.

END PROCEDURE.

PROCEDURE WinExec EXTERNAL "kernel32.dll":
  DEF INPUT  PARAM prg_name                          AS CHARACTER.
  DEF INPUT  PARAM prg_style                         AS SHORT.
END PROCEDURE.
