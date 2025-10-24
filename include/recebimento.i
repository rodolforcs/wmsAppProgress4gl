//Defini‡Æo de tabelas tempor rias utilizadas para RECEBIMENTO WMS ESTOQUE - API REST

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
    
DEFINE TEMP-TABLE tt-it-doc-fisico NO-UNDO    
    FIELD cod-emitente      LIKE it-doc-fisico.cod-emitente
    FIELD nro-docto         LIKE it-doc-fisico.nro-docto
    FIELD serie-docto       LIKE it-doc-fisico.serie-docto
    FIELD sequencia         LIKE it-doc-fisico.sequencia
    FIELD it-codigo         LIKE it-doc-fisico.it-codigo
    FIELD desc-item         LIKE item.desc-item
    FIELD quantidade        LIKE it-doc-fisico.quantidade
    FIELD un                LIKE it-doc-fisico.un          
    FIELD controla-lote     AS LOGICAL
    FIELD controla-ender    AS LOGICAL
    FIELD qtde-conferida    AS DECIMAL DECIMALS 4
    FIELD numero-ordem      LIKE ordem-compra.numero-ordem
    FIELD num-pedido        LIKE ordem-compra.num-pedido
    FIELD versao            AS INTEGER    
    //FIELD hr-ult-alter      AS CHAR
    FIELD usuario-ult-alter AS CHAR
    //FIELD data-ult-alter    AS DATE
    FIELD hash-state        AS CHAR.
    
DEFINE TEMP-TABLE tt-rat-lote NO-UNDO    
    FIELD cod-emitente LIKE rat-lote.cod-emitente
    FIELD nro-docto    LIKE rat-lote.nro-docto
    FIELD serie-docto  LIKE rat-lote.serie-docto
    FIELD sequencia    LIKE rat-lote.sequencia
    FIELD lote         LIKE rat-lote.lote    
    FIELD dt-vali-lote LIKE rat-lote.dt-vali-lote
    FIELD cod-refer    LIKE rat-lote.cod-refer
    FIELD quantidade   LIKE rat-lote.quantidade
    FIELD cod-localiz  LIKE rat-lote.cod-localiz
    FIELD cod-depos    LIKE rat-lote.cod-depos
    FIELD it-codigo    LIKE rat-lote.it-codigo.
