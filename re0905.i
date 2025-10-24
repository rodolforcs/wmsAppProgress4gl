/*******************************************************************
**  RE0905.I1 - Include para imprimir ficha para contagem
*******************************************************************/
assign c-descricao = item.desc-item
       c-linha-1   = string(c-empresa,"x(31)")
       c-tpcontr   = IF ITEM.tipo-contr = 4 THEN "Debito Direto" ELSE "Estoque".
IF string(it-doc-fisico.ct-codigo,"x(14)") <> " " THEN ASSIGN c-tpcontr = "Debito Direto".
    
{utp/ut-liter.i RECEBIMENTO_FISICO * r}
assign c-linha-2 = trim(return-value) + "              "
/****   + string(da-data-proc,"99/99/9999")  *****/
       c-linha-3 = c-lb-docto + ": " + string(doc-fisico.nro-docto, "x(12)") + " "
                 + c-lb-serie + ": " + string(doc-fisico.serie, "x(2)").
{utp/ut-liter.i Emitente * r}
assign c-linha-3 = c-linha-3 + "  " + trim(return-value) + ": " + string(c-emitente,"x(12)")
       c-linha-4 = c-lb-tipo + ": "  + string(doc-fisico.tipo-nota, "9") + " - " + c-tipo-nota.
{utp/ut-liter.i Seq * r}
assign c-linha-4 = c-linha-4 + "  " + trim(return-value) + ": " + string(it-doc-fisico.sequencia, ">>9").
/**{utp/ut-liter.i Est * r}
assign c-linha-5 = trim(return-value) + ": " + doc-fisico.cod-estabel. **/
{utp/ut-liter.i Dep * r}
assign c-linha-5 = trim(return-value) + ": " + it-doc-fisico.cod-depos.
{utp/ut-liter.i Pedido * r}
assign c-linha-5 = c-linha-5 + "   " + trim(return-value) + ": " + string(it-doc-fisico.num-pedido,"9999999").
{utp/ut-liter.i Data_Ent * r}
assign c-linha-5 = c-linha-5 + "   " + trim(return-value) + ": " + string(d-entrega,"99/99/9999").
/**{utp/ut-liter.i Localizacao * r}
assign c-linha-6 = trim(return-value) + ": " + string(it-doc-fisico.cod-localiz,"x(10)").**/
{utp/ut-liter.i Localiz * r}
assign c-linha-6 = trim(return-value) + ": " + string(w-cod-localiz,"x(10)"). 
{utp/ut-liter.i Lote * r}
assign c-linha-6 = c-linha-6 + " " + trim(return-value) + ": " + string(c-lote,"x(10)").
{utp/ut-liter.i Ficha CQ * r}
assign c-linha-6 = c-linha-6 + " " + trim(return-value) + ": " + string(c-ficha,">>99999").
/**{utp/ut-liter.i Refer * r}
assign c-linha-7 = trim(return-value) + ": " + string(it-doc-fisico.cod-refer,"x(10)"). **/
{utp/ut-liter.i Requis * r}
assign c-linha-7 = trim(return-value) + ": " + string(c-requis,"x(20)").
{utp/ut-liter.i Ordem * r}
assign c-linha-7 = c-linha-7 + "   " + trim(return-value) + ": " + string(it-doc-fisico.numero-ordem,"9999999,99").
{utp/ut-liter.i CC * r}
assign c-linha-7 = c-linha-7 + "   " + trim(return-value) + ": " + string(it-doc-fisico.ct-codigo,"x(14)").
{utp/ut-liter.i Item * r}
assign c-linha-8 = trim(return-value) + ": " + item.it-codigo.
{utp/ut-liter.i Un * r}
assign c-linha-8 = c-linha-8 + "   " + trim(return-value) + ": " + item.un.
{utp/ut-liter.i Fm * r}
assign c-linha-8 = c-linha-8 + "   " + trim(return-value) + ": " + item.fm-codigo.
{utp/ut-liter.i TC * r}
assign c-linha-8 = c-linha-8 + "   " + trim(return-value) + ": " + c-tpcontr.
{utp/ut-liter.i Desc * r}
assign c-linha-9 = trim(return-value) + ": " + c-descricao
       c-linha-9a = substring(it-doc-fisico.narrativa,1,130).
{utp/ut-liter.i QUANTIDADE * r}
assign c-linha-10 = trim(return-value) + ":".
disp /**c-traco[1]        skip
     c-linha-1   at  1 skip
     c-linha-2   at  1 skip
     c-traco[2]        skip  ***/
     c-linha-3   at  1 skip
     c-traco[3]        skip
     c-linha-4   at  1 skip
     c-traco[4]        skip
     c-linha-5   at  1 skip
     c-traco[5]        skip
     c-linha-6   at  1 skip
     c-traco[6]        skip
     c-linha-7   at  1 skip
     c-traco[7]        skip
     c-linha-8   at  1 skip
     c-traco[8]        skip
     c-linha-9   at  1 skip
     c-linha-9a  AT  1 Skip
     c-traco[9]        skip
     c-linha-10  at  1 skip
     c-traco[10]       skip(2)
     with stream-io no-box no-label width 135 frame f-saida-imp.
     down with FRAME f-saida-imp.   

/* fim do include */

/****
============================= Table: item ===============================

Flags: <c>ase sensitive, <i>ndex component, <m>andatory, <v>iew component

Order Field Name                Data Type   Flags Format          Initial
----- ------------------------- ----------- ----- --------------- ----------
   10 it-codigo                 char        im    x(16)
   20 descricao-1               char        m     x(18)
   25 descricao-2               char        m     x(18)
   30 un                        char        im    xx
   40 compr-fabric              inte        im    >9              1
   50 ge-codigo                 inte        im    >9              0
   60 fm-codigo                 char        im    x(8)
   70 data-implant              date        m     99/99/9999      Today
   80 data-liberac              date        m     99/99/9999      Today
  100 path                      char              x(40)
  110 codigo-refer              char        im    x(20)
  120 inform-compl              char        m     x(16)
  130 niv-mais-bai              inte        im    >9              0
  159 loc-unica                 logi        m     Sim/NÆo         yes
  161 tipo-con-est              inte        m     >9              1
  162 deposito-pad              char        im    x(03)
  163 ciclo-contag              inte        m     >>9             0
  164 data-ult-con              date              99/99/9999      01/01/0001
  165 variac-acum               deci-4      m     ->>>>,>>9.9999  0
  166 curva-abc                 logi        m     Sim/NÆo         no
  170 data-ult-ent              date              99/99/9999      ?
  180 data-ult-sai              date              99/99/9999      ?
  185 data-base                 date              99/99/9999      ?
  190 data-ult-rep              date              99/99/9999      ?
  200 cod-obsoleto              inte        m     >9              1
  210 consumo-prev              deci-4      m     >>>>,>>9.9999   0
  220 consumo-aad               deci-4      m     ->>>>,>>9.9999  0
  227 cod-comprado              char        im    x(12)
  230 demanda                   inte        im    >9              1
  240 emissao-ord               inte        m     >9              1
  250 classif-abc               inte        m     >9              3
  260 politica                  inte        im    >9              1
  270 periodo-fixo              inte        m     >>9             1
  280 tempo-segur               inte        m     >>9             7
  285 quant-segur               deci-4      m     >>>>,>>9.9999   0
  290 res-int-comp              inte        m     >>>9            0
  295 res-for-comp              inte        m     >>>9            0
  300 res-cq-comp               inte        m     >>>9            0
  305 ressup-fabri              inte        m     >>>9            0
  306 res-cq-fabri              inte        m     >>>9            0
  310 lote-multipl              deci-4      m     >>>>,>>9.9999   1
  315 tipo-lote-ec              inte        m     >9              1
  320 lote-economi              deci-4      m     >>>>,>>9.9999   1
  330 fator-refugo              deci-2      m     >9.99           0
  340 quant-perda               deci-4      m     >>>>,>>9.9999   0
  350 classe-repro              inte        m     >9              1
  355 contr-qualid              logi        m     Sim/NÆo         no
  360 class-fiscal              char        im    9999.99.99
  380 aliquota-ipi              deci-2      m     >>9.99          0
  390 codigo-orig               inte        m     >9              1
  400 cd-trib-icm               inte        m     >9              1
  405 cd-trib-ipi               inte        m     >9              1
  410 peso-liquido              deci-5      m     >>>,>>9.99999   0
  420 fator-conver              deci-5      m     >,>>9.99999     1
  460 tipo-desc-nt              inte        m     >9              1
  465 baixa-estoq               logi        m     Sim/NÆo         yes
  470 moeda-padrao              inte        m     >9              0
  480 preco-base                deci-4      m     >>>>>,>>>,>>9.9 0
  520 preco-ul-ent              deci-4      m     >>>>>,>>>,>>9.9 0
  530 preco-repos               deci-4      m     >>>>>,>>>,>>9.9 0
  540 cd-planejado              char        im    x(12)
  550 nr-linha                  inte        im    >>9             0
  560 tipo-requis               inte        im    >9              1
  570 cap-est-fabr              deci-4      m     >>>>,>>9.9999   0
  580 tipo-contr                inte        im    >9              2
  590 tipo-est-seg              inte              >9              1
  610 dt-ult-ben                date              99/99/9999      ?
  640 ft-conversao              deci-0      m     >>>>>>>>>9      0
  650 dec-ftcon                 inte        m     9               0
  660 pm-ja-calc                logi        m     Sim/NÆo         no
  670 fraciona                  logi        m     Sim/NÆo         yes
  680 reporte-mob               inte        m     >9              1
  690 ind-item-fat              logi        m     Sim/NÆo         yes
  700 peso-bruto                deci-5      m     >>>,>>9.99999   0
  710 cd-trib-iss               inte        m     >9              1
  720 aliquota-ISS              deci-2      m     >>9.99          0
  730 ind-imp-desc              inte        m     >9              1
  740 ind-ipi-dife              logi        m     Sim/NÆo         no
  760 lote-minimo               deci-4      m     >>>>,>>9.9999   1
  770 ind-inf-qtf               logi              Sim/NÆo         no
  780 vl-mat-ant                deci-4      m     >>>>,>>>,>>9.99 0
  790 vl-mob-ant                deci-4      m     >>>>,>>>,>>9.99 0
  800 responsavel               char        m     x(12)
  810 usuario-alt               char              x(12)           ?
  820 data-obsol                date              99/99/9999      ?
  830 usuario-obsol             char              x(12)
  840 criticidade               inte        m     >9              1
  870 horiz-fixo                inte        m     >>9             0
  880 lote-mulven               deci-4      m     >>>>,>>9.9999   1
  890 cod-servico               inte        im    >>>>9           0
  900 comprim                   deci-3      m     >>>,>>9.999     0
  910 largura                   deci-3      m     >>>,>>9.999     0
  920 altura                    deci-3      m     >>>,>>9.999     0
 1010 qt-max-ordem              deci-4            >>>>,>>9.9999   ?
 1020 perm-saldo-neg            inte        m     >9              1
 1030 dt-pr-fisc                date              99/99/9999      ?
 1040 preco-fiscal              deci-4      m     >>>>,>>>,>>9.99 0
 1050 ct-codigo                 char        m     x(8)
 1060 sc-codigo                 char        m     x(8)
 1070 pr-sem-tx                 deci-4      m     >>>>,>>>,>>9.99 0
 1080 div-ordem                 inte        m     >9              1
 1090 cod-estabel               char        im    x(3)
 1100 cod-produto               char        im    x(16)
 1110 fm-cod-com                char        i     x(8)
 1120 ft-conv-fmcoml            deci-0      m     >>>>>>>>>9      0
 1130 volume                    deci-5      m     >>>,>>>,>>9.999 0
 1190 desc-nacional             char              x(36)
 1200 desc-inter                char              x(36)
 1210 ind-especifico            logi              Sim/NÆo         no
 1220 per-min-luc               deci-2            >>9.99          0
 1230 ind-backorder             logi              Sim/NÆo         no
 1240 rep-prod                  inte        m     >9              1
 1250 cd-formula                inte              >9              1
 1260 cd-origem                 inte              >9              1
 1270 tp-cons-prev              deci-0            9               0
 1290 tp-aloc-lote              inte              >9              1
 1310 tp-desp-padrao            inte              >>9             0
 1320 id-grade                  logi              Sim/NÆo         no
 1330 nat-despesa               inte        i     >>>9            0
 1340 tp-adm-lote               inte              >9              1
 1350 per-rest-icms             deci-2      m     >>9.99          0
 1360 niv-rest-icms             char              x(1)
 1370 concentracao              deci-4      m     >>>9,9999       0
 1380 rendimento                deci-4      m     >>>9,9999       0
 1390 nivel                     inte        m     9               0
 1400 tipo-insp                 inte        m     >9              1
 1410 perc-nqa                  deci-3            >>>9.999        0
 1420 per-rest-fora             deci-2            >>9.99          0
 1430 niv-rest-fora             char              x(1)
 1440 nr-item-dcr               inte              >>>>>9          0
 1450 tx-importacao             deci-3            >>9.999         0
 1460 prioridade                inte        m     999             0
 1470 tipo-sched                inte        m     >9              1
 1480 atu-conf                  logi              Sim/NÆo         yes
 1490 isencao-import            inte              >9              1
 1500 resumo-mp                 inte        im    >9              1
 1510 ind-serv-mat              inte              >9              2
 1520 cod-refer                 char              x(8)
 1530 niv-mps                   inte              >9              0
 1540 calc-cons-prev            inte        m     >9              1
 1550 var-transf                deci-2      m     >>9.99          0
 1560 var-rep                   deci-2      m     >>9.99          0
 1570 var-req-maior             deci-2            >>9.99          0
 1580 var-req-menor             deci-2            >>9.99          0
 1590 rv-codigo                 char        m     x(8)
 1600 de-codigo-prin            char        m     x(16)
 1610 contr-plan                inte        im    >9              1
 1620 calc-lead-time            inte              >9              1
 1630 dec-conv-fmcoml           inte        m     9               0
 1640 fase-medio                inte              >9              1
 1650 revisao                   char        m     x(8)
 1660 cod-auxiliar              char        i     x(40)
 1670 var-mob-maior             deci-2            >>9.99          0
 1680 var-mob-menor             deci-2            >>9.99          0
 1690 it-demanda                char              x(16)
 1700 perc-demanda              deci-2            >>9.99          100
 1710 cd-folh-lote              char        i     x(8)
 1720 cd-folh-item              char        i     x(8)
 1730 valor-ipi-beb             deci-5            >>>,>>>,>>9.999 0
 1740 esp-beb                   inte              99              0
 1750 enquad-beb                inte              >9              0
 1760 tipo-recip-beb            inte              99              1
 1770 capac-recip-beb           inte              >9              1
 1780 rot-quant                 logi              Sim/NÆo         no
 1790 rot-revis                 logi              Sim/NÆo         no
 1800 rot-refer                 logi              Sim/NÆo         no
 1820 alt-refer                 logi              Sim/NÆo         yes
 1830 tipo-atp                  inte              >9              1
 1840 fator-reaj-icms           deci-8            >>>>>>,>>>,>>9. 0
 1850 incentivado               logi              Sim/NÆo         no
 1920 prefixo-lote              char              x(5)
 1930 Nr-ult-peca               inte              99999           0
 1940 tp-lote-minimo            logi              Ponto da grade/ yes
 1950 tp-lote-multiplo          logi              Ponto da grade/ yes
 1960 tp-lote-econom            logi              Ponto da grade/ yes
 1970 quant-pacote              deci-4            >>>>,>>9.9999   0
 1980 -aplicacao           char              x(17)
 2000 cod-localiz               char        i     x(10)
 2010 sit-aloc                  inte              >9              1
 2020 cd-tag                    char              x(16)
 2030 cod-tax                   inte              >>>9            0
 2040 cod-tax-serv              inte              >>>9            0
 2050 desc-item                 char        i     x(60)
 2060 narrativa                 char              x(2000)
 2070 log-carac-tec             logi        m     Sim/NÆo         yes
 2080 cod-lista-destino         char              x(8)
 2090 log-atualiz-via-mmp       logi              Sim/NÆo         no
 2110 vl-var-max                deci-2            ->>>,>>>,>>9.99 0
 2120 vl-var-min                deci-2            ->>>,>>>,>>9.99 0
 2130 qt-var-max                deci-2            ->>>,>>>,>>9.99 0
 2140 qt-var-min                deci-2            ->>>,>>>,>>9.99 0
 2160 reporte-ggf               inte        m     >9              1
 2170 cod-imagem                char              x(30)
 2180 cd-referencia             char              x(4)
 2190 conv-tempo-seg            logi              Sim/NÆo         no
 2200 char-1                    char              x(100)
 2210 char-2                    char              x(100)
 2220 dec-1                     deci-8            ->>>>>>>>>>>9.9 0
 2230 dec-2                     deci-8            ->>>>>>>>>>>9.9 0
 2240 INT-1                     inte              ->>>>>>>>>9     0
 2250 int-2                     inte              ->>>>>>>>>9     0
 2260 log-1                     logi              Sim/NÆo         no
 2270 log-2                     logi              Sim/NÆo         no
 2280 data-1                    date              99/99/9999      ?
 2290 data-2                    date              99/99/9999      ?
 2300 ind-confprodcom           logi              Sim/NÆo         no
 2310 nivel-apr-requis          inte              >>9             0
 2320 nivel-apr-solic           inte              >>9             0
 2330 nivel-apr-manut           inte              >>9             0
 2340 nivel-apr-compra          inte              >>9             0
 2350 ind-prev-demanda          inte        m     >9              1
 2360 ind-calc-meta             inte        m     >9              1
 2370 val-fator-custo-dis       deci-2      m     >>>,>>9.99      0
 2380 qtd-refer-custo-dis       deci-2            >>>,>>9.99      1
 2390 qtd-batch-padrao          deci-4      m     ->>>>,>>9.9999  1
 2400 log-utiliza-batch-padrao  logi        m     Sim/NÆo         no
 2410 ind-quotas                logi              Sim/NÆo         no
 2420 nr-pontos-quotas          inte              ->,>>>,>>9      0
 2430 check-sum                 char              x(20)
 2440 num-id-item               inte        im    >,>>>,>>9       0
 2450 ind-refugo                inte        m     >9              1
 2460 log-necessita-li          logi              Sim/NÆo         yes

============================= Table: ordem-compra =======================

Flags: <c>ase sensitive, <i>ndex component, <m>andatory, <v>iew component

Order Field Name                Data Type   Flags Format          Initial
----- ------------------------- ----------- ----- --------------- ----------
   10 numero-ordem              inte        im    zzzzz9,99       0
   20 it-codigo                 char        im    X(16)
   30 natureza                  inte        m     >9              1
   40 situacao                  inte        im    >9              1
   50 origem                    inte        m     >9              1
   60 op-codigo                 inte        m     >>>>9           0
   70 data-emissao              date        im    99/99/9999      today
   80 ct-codigo                 char        m     x(8)
   90 sc-codigo                 char        m     x(8)
  100 requisitante              char        im    X(12)
  110 dep-almoxar               char        m     X(03)
  120 ordem-servic              inte        im    >>>,>>>,>>9     0
  130 cod-comprado              char        im    X(12)
  140 narrativa                 char        m     X(2000)
  150 num-pedido                inte        im    >>>>>,>>9       0
  160 data-pedido               date        i     99/99/9999      ?
  170 cod-emitente              inte        im    >>>>>>>>9       0
  180 data-cotacao              date              99/99/9999      ?
  190 preco-orig                deci-5      m     >>>>>,>>>,>>9.9 0
  200 preco-unit                deci-5      m     >>>>>,>>>,>>9.9 0
  210 pre-unit-for              deci-5      m     >>>>>,>>>,>>9.9 0
  220 preco-fornec              deci-5      m     >>>>>,>>>,>>9.9 0
  230 nr-alt-preco              inte        m     >9              0
  240 mo-codigo                 inte        m     >9              0
  250 codigo-ipi                logi        m     Sim/NÆo         no
  260 aliquota-ipi              deci-2      m     >>9.99          10
  270 codigo-icm                inte        m     >9              2
  280 aliquota-icm              deci-2      m     >>9.99          17
  290 aliquota-iss              deci-2      m     >>9.99          6
  300 frete                     logi        m     Sim/NÆo         no
  310 valor-frete               deci-4      m     >>>,>>>,>>9.999 0
  320 taxa-financ               logi        m     Sim/NÆo         yes
  330 valor-taxa                deci-4      m     >>9.9999        0
  340 saldo-emb                 deci-2            >>>,>>9.99      0
  341 perc-descto               deci-5      m     >9.99999        0
  350 saldo-gi                  deci-2      i     >>>,>>9.99      0
  351 cod-cond-pag              inte        im    >>9             0
  360 prazo-entreg              inte        m     >,>>9           0
  370 contato                   char        m     X(12)
  380 impr-ficha                logi        im    Sim/NÆo         yes
  390 comentarios               char        m     X(76)
  400 usuario                   char        m     X(12)
  410 data-atualiz              date        m     99/99/9999      today
  420 hora-atualiz              char        m     X(08)
  430 nr-ord-orig               inte        im    >>>,>>>,>>9     0
  440 cod-estabel               char        im    x(3)
  470 ind-reajuste              deci-2      m     >>9.99          0
  480 linha                     inte        m     999             0
  520 cod-refer                 char        m     x(8)
  530 nr-processo               inte        im    999,999         0
  540 valor-descto              deci-4            >>>,>>>,>>9.999 0
  550 nr-dias-taxa              inte        m     >>9             30
  560 tp-despesa                inte              >>9             0
  590 qt-acum-nec               deci-4            >>>>>,>>9.9999  0
  600 qt-acum-rec               deci-4            >>>>>,>>9.9999  0
  610 qt-acum-dev               deci-4            >>>>>,>>9.9999  0
  620 ind-extrac                logi              Sim/NÆo         no
  640 cons-mrp                  logi              Sim/NÆo         yes
  650 cons-pmp                  logi              Sim/NÆo         yes
  660 item-pai                  char        m     x(16)
  670 cod-roteiro               char        m     x(16)
  680 op-seq                    inte        m     >>>9            0
  690 num-ord-inv               inte        i     >>>,>>>,>>9     0
  700 nr-requisicao             inte        im    >>>,>>9         0
  710 sequencia                 inte        im    >>9             0
  720 reaj-tabela               logi              Sim/NÆo         no
  730 nr-tab                    char        im    x(10)
  740 ep-codigo                 inte              >>9             0
  760 conta-contabil            char              x(17)
  780 nr-seq-contr              inte              >>9             0
  790 ordem-emitida             logi              Sim/NÆo         no
  800 expectativa               logi              Sim/NÆo         no
  810 qt-solic                  deci-4            >>>,>>>,>>9.999 0
  820 cota-ordem                inte              9               1
  830 seq-evento                inte              >9              0
  840 pend-aprov                inte              >9              1
  850 perc-vat                  deci-2            >>9.99          0
  860 perc-sales-tax            deci-2            >>9.99          0
  870 cod-maq-origem            inte              999             0
  880 num-processo-mp           inte              >>>>>>>>9       0
  890 char-1                    char              x(100)
  900 char-2                    char              x(100)
  910 dec-1                     deci-8            ->>>>>>>>>>>9.9 0
  920 dec-2                     deci-8            ->>>>>>>>>>>9.9 0
  930 int-1                     inte              ->>>>>>>>>9     0
  940 int-2                     inte              ->>>>>>>>>9     0
  950 log-1                     logi              Sim/NÆo         no
  960 log-2                     logi              Sim/NÆo         no
  970 data-1                    date              99/99/9999      ?
  980 data-2                    date              99/99/9999      ?
  990 cod-transp                inte              >>,>>9          0
 1000 num-id-documento          inte        i     999999999       0
 1010 nr-contrato               inte        im    >>>>>>>>9       0
 1020 num-seq-item              inte        m     >,>>9           0
 1030 sit-ordem-contrat         inte              >9              1
 1040 dat-ordem                 date              99/99/9999      TODAY
 1050 check-sum                 char              x(20)
 1060 prioridade-aprov          inte              >>9             0
 1070 origem-aprov              inte              9               1
 1080 gera-edi                  logi        m     Sim/Nao         yes
 1090 cod-estab-gestor          char        m     X(3)
 1100 licenca-import            char              X(20)
 1110 loc-entrega               char              x(30)

============================= FIELD SUMMARY =============================
============================= Table: it-doc-fisico ======================

Flags: <c>ase sensitive, <i>ndex component, <m>andatory, <v>iew component

Order Field Name                Data Type   Flags Format          Initial
----- ------------------------- ----------- ----- --------------- ----------
   10 nro-docto                 char        im    x(16)
   20 serie-docto               char        im    x(5)
   30 cod-emitente              inte        im    >>>>>>>>9       0
   40 sequencia                 inte        im    >>>>9           0
   50 it-codigo                 char        im    X(16)
   60 quantidade                deci-4      m     >>>>>,>>9.9999  0
   70 qt-do-forn                deci-4      m     >>>>,>>>,>>9.99 0
   80 nro-comp                  char        m     x(16)
   90 serie-comp                char        m     x(5)
  100 nat-comp                  char        m     x(06)
  110 seq-comp                  inte              >>>>9           0
  120 quant-conf                deci-4      m     >>>>>,>>9.9999  0
  130 quant-devol               deci-4      m     >>>>>,>>9.9999  0
  140 valor                     deci-2      m     >,>>>,>>>,>>9.9 0
  250 tipo-nota                 inte        im    >9              1
  260 cod-depos                 char        m     x(3)
  270 cod-refer                 char        m     x(8)
  290 lote                      char        m     x(10)
  300 un                        char        m     xx
  440 dt-vali-lote              date              99/99/9999      ?
  450 dt-nota-dev               date              99/99/9999      TODAY
  460 nr-ord-produ              inte              >>>,>>>,>>9     0
  470 nr-ficha                  inte              >>>>,>>9        0
  480 cod-localiz               char              x(10)
  490 conta-contabil            char              x(17)
  500 char-1                    char              x(100)
  510 char-2                    char              x(100)
  520 dec-1                     deci-8            ->>>>>>>>>>>9.9 0
  530 dec-2                     deci-8            ->>>>>>>>>>>9.9 0
  540 int-1                     inte              ->>>>>>>>>9     0
  550 int-2                     inte              ->>>>>>>>>9     0
  560 log-1                     logi              Sim/NÆo         no
  570 log-2                     logi              Sim/NÆo         no
  580 data-1                    date              99/99/9999      ?
  590 data-2                    date              99/99/9999      ?
  600 check-sum                 char              x(20)
  610 baixa-ce                  logi        m     Sim/Nao         yes
  620 cod-roteiro               char              x(16)
  630 ct-codigo                 char        m     x(8)
  640 data-comp                 date              99/99/9999      ?
  650 desconto                  deci-2[2]   m     >>>>,>>>,>>9.99 0
  660 despesas                  deci-2[2]   m     >>>>,>>>,>>9.99 0
  670 dt-nota-comp              date              99/99/9999      ?
  680 emite-comp                inte        m     >>>>>9          0
  690 encerra-pa                logi        m     Sim/Nao         no
  700 item-pai                  char              x(16)
  710 fifo-oc                   logi              Sim/Nao         no
  720 narrativa                 char        m     x(2000)
  730 nr-pd-seq                 inte        m     >>,>>9          0
  740 nr-pedcli                 char        m     x(12)
  750 num-ord-inv               inte              >>>,>>9         0
  760 num-pedido                inte              >>>>>,>>9       0
  770 numero-ordem              inte        m     zzzzz9,99       0
  780 op-codigo                 inte              >>>9            0
  790 parcela                   inte        m     >>>>9           0
  800 peso-liquido              deci-5      m     >>>>,>>9.99999  0
  810 vl-frete                  deci-2            ->>>,>>>,>>9.99 0
  820 preco-total               deci-2[2]   m     >>>>,>>>,>>9.99 0
  830 preco-unit                deci-5[2]   m     >>>,>>>,>>9.999 0
  840 qt-etiquetas              inte              zz9             1
  850 qt-real                   deci-4      m     >>>>>,>>9.9999  0
  860 sc-codigo                 char        m     x(8)
  870 vl-unit-mob               deci-2            ->>>,>>>,>>9.99 0
  880 reabre-pd                 logi        m     Sim/Nao         no
  890 num-seq-event             inte        m     >,>>9           0
  900 qt-saldo                  deci-4            >>>,>>9.9999    0

============================= INDEX SUMMARY =============================
============================= Table: it-doc-fisico ======================

Flags: <p>rimary, <u>nique, <w>ord, <a>bbreviated, <i>nactive, + asc, - desc

Flags Index Name                       Cnt Field Name
----- -------------------------------- --- ---------------------------------
pu    documento                          5 + serie-docto
                                           + nro-docto
                                           + cod-emitente
                                           + tipo-nota
                                           + sequencia

      item                               1 + it-codigo
*********/

