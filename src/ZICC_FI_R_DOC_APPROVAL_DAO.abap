*&---------------------------------------------------------------------*
*&  Include           ZICC_FI_R_DOC_APPROVAL_DAO
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*&  FORM get_data
*&---------------------------------------------------------------------*
FORM get_data .

  CLEAR: gt_docapv, gv_total.

  "------------------------------
  " Local Data Types
  "------------------------------
  TYPES: BEGIN OF ty_key,
           bukrs TYPE bkpf-bukrs,
           belnr TYPE bkpf-belnr,
           gjahr TYPE bkpf-gjahr,
         END OF ty_key.

  TYPES: BEGIN OF ty_base,
           bukrs  TYPE bkpf-bukrs,
           belnr  TYPE bkpf-belnr,
           gjahr  TYPE bkpf-gjahr,
           blart  TYPE bkpf-blart,
           budat  TYPE bkpf-budat,
           lifnr  TYPE bseg-lifnr,
           dmbtr  TYPE bseg-dmbtr,
           name1  TYPE lfa1-name1,
           land1  TYPE lfa1-land1,
           butxt  TYPE t001-butxt,
           waers  TYPE t001-waers,
         END OF ty_base.

  TYPES: BEGIN OF ty_bset_raw,
           bukrs TYPE bset-bukrs,
           belnr TYPE bset-belnr,
           gjahr TYPE bset-gjahr,
           hwste TYPE bset-hwste,
         END OF ty_bset_raw.

  TYPES: BEGIN OF ty_bset_sum,
           bukrs TYPE bset-bukrs,
           belnr TYPE bset-belnr,
           gjahr TYPE bset-gjahr,
           hwste TYPE bset-hwste,
         END OF ty_bset_sum.

  TYPES: BEGIN OF ty_appr,
           bukrs    TYPE zicc_fi_t_docapv-bukrs,
           belnr    TYPE zicc_fi_t_docapv-belnr,
           gjahr    TYPE zicc_fi_t_docapv-gjahr,
           approved TYPE zicc_fi_t_docapv-approved,
           usnam    TYPE zicc_fi_t_docapv-usnam,
           erdat    TYPE zicc_fi_t_docapv-erdat,
           erzet    TYPE zicc_fi_t_docapv-erzet,
         END OF ty_appr.

  DATA: lt_keys_all TYPE STANDARD TABLE OF ty_key,
        lt_keys_pg  TYPE STANDARD TABLE OF ty_key,
        lt_base     TYPE STANDARD TABLE OF ty_base,
        lt_bset_raw TYPE STANDARD TABLE OF ty_bset_raw,
        lt_bset_sum TYPE STANDARD TABLE OF ty_bset_sum,
        lt_appr     TYPE STANDARD TABLE OF ty_appr.

  DATA: ls_key      TYPE ty_key,
        ls_base     TYPE ty_base,
        ls_bsetr    TYPE ty_bset_raw,
        ls_bsets    TYPE ty_bset_sum,
        ls_ap       TYPE ty_appr,
        lv_usd      TYPE bapicurr-bapicurr.

  "----------------------------------------------
  " Step 1: keys from BSEG (KOART = K) with a fallback to BKPF table
  "   - DISTINCT to avoid repiting duplicated positions
  "----------------------------------------------
  DATA lv_need TYPE i.
  lv_need = p_page * p_size.

  SELECT DISTINCT bukrs
                  belnr
                  gjahr
         UP TO lv_need ROWS
    INTO TABLE lt_keys_all
    FROM bseg
    WHERE bukrs IN so_bukrs
      AND belnr IN so_belnr
      AND gjahr IN so_gjahr
      AND koart = 'K'.

  " Fallback: whether there're no positions of type KOART=K, we bring all the headers from the BKPF table
  IF lt_keys_all IS INITIAL.
    SELECT bukrs
           belnr
           gjahr
           UP TO lv_need ROWS
      INTO TABLE lt_keys_all
      FROM bkpf
      WHERE bukrs IN so_bukrs
        AND belnr IN so_belnr
        AND gjahr IN so_gjahr.
  ENDIF.

  IF lt_keys_all IS INITIAL.
    gv_total = 0.
    RETURN.
  ENDIF.

  " Pagination Window
  DATA lv_start TYPE i.
  DATA lv_end   TYPE i.

  lv_start = ( p_page - 1 ) * p_size + 1.
  IF lv_start < 1.
    lv_start = 1.
  ENDIF.
  lv_end   = p_page * p_size.
  IF lv_end > LINES( lt_keys_all ).
    lv_end = LINES( lt_keys_all ).
  ENDIF.

  CLEAR lt_keys_pg.
  LOOP AT lt_keys_all INTO ls_key FROM lv_start TO lv_end.
    APPEND ls_key TO lt_keys_pg.
  ENDLOOP.

  IF lt_keys_pg IS INITIAL.
    gv_total = 0.
    RETURN.
  ENDIF.

  "----------------------------------------------
  " Step 2: BASE (BKPF/BSEG/LFA1/T001) only for the page
  "----------------------------------------------
  SELECT a~bukrs
         a~belnr
         a~gjahr
         a~blart
         a~budat
         s~lifnr
         s~dmbtr
         l~name1
         l~land1
         c~butxt
         c~waers
    INTO TABLE lt_base
    FROM bkpf AS a
      INNER JOIN bseg AS s
        ON  s~bukrs = a~bukrs
        AND s~belnr = a~belnr
        AND s~gjahr = a~gjahr
      LEFT JOIN lfa1 AS l
        ON  l~lifnr = s~lifnr
      INNER JOIN t001 AS c
        ON  c~bukrs = a~bukrs
    FOR ALL ENTRIES IN lt_keys_pg
    WHERE a~bukrs = lt_keys_pg-bukrs
      AND a~belnr = lt_keys_pg-belnr
      AND a~gjahr = lt_keys_pg-gjahr
      AND s~koart = 'K'.

  IF lt_base IS INITIAL.
    gv_total = 0.
    RETURN.
  ENDIF.

  "----------------------------------------------
  " Step 3: BSET (raw) and summation feature
  "----------------------------------------------
  CLEAR lt_bset_raw.
  SELECT bukrs
         belnr
         gjahr
         hwste
    INTO TABLE lt_bset_raw
    FROM bset
    FOR ALL ENTRIES IN lt_keys_pg
    WHERE bukrs = lt_keys_pg-bukrs
      AND belnr = lt_keys_pg-belnr
      AND gjahr = lt_keys_pg-gjahr.

  CLEAR lt_bset_sum.
  SORT lt_bset_raw BY bukrs belnr gjahr.
  LOOP AT lt_bset_raw INTO ls_bsetr.
    READ TABLE lt_bset_sum INTO ls_bsets
         WITH KEY bukrs = ls_bsetr-bukrs
                  belnr = ls_bsetr-belnr
                  gjahr = ls_bsetr-gjahr.
    IF sy-subrc = 0.
      ls_bsets-hwste = ls_bsets-hwste + ls_bsetr-hwste.
      MODIFY lt_bset_sum FROM ls_bsets INDEX sy-tabix.
    ELSE.
      CLEAR ls_bsets.
      ls_bsets-bukrs = ls_bsetr-bukrs.
      ls_bsets-belnr = ls_bsetr-belnr.
      ls_bsets-gjahr = ls_bsetr-gjahr.
      ls_bsets-hwste = ls_bsetr-hwste.
      APPEND ls_bsets TO lt_bset_sum.
    ENDIF.
  ENDLOOP.
  SORT lt_bset_sum BY bukrs belnr gjahr.

  "----------------------------------------------
  " Step 4: Approval States (Z) for the page
  "----------------------------------------------
  CLEAR lt_appr.
  SELECT bukrs
         belnr
         gjahr
         approved
         usnam
         erdat
         erzet
    INTO TABLE lt_appr
    FROM zicc_fi_t_docapv
    FOR ALL ENTRIES IN lt_keys_pg
    WHERE bukrs = lt_keys_pg-bukrs
      AND belnr = lt_keys_pg-belnr
      AND gjahr = lt_keys_pg-gjahr.
  SORT lt_appr BY bukrs belnr gjahr.

  "----------------------------------------------
  " Step 5: Accounting Document Consolidation + USD conversion
  "----------------------------------------------
  LOOP AT lt_base INTO ls_base.

    CLEAR gs_docapv.
    gs_docapv-bukrs = ls_base-bukrs.
    gs_docapv-belnr = ls_base-belnr.
    gs_docapv-gjahr = ls_base-gjahr.
    gs_docapv-blart = ls_base-blart.
    gs_docapv-budat = ls_base-budat.
    gs_docapv-lifnr = ls_base-lifnr.
    gs_docapv-dmbtr = ls_base-dmbtr.
    gs_docapv-name1 = ls_base-name1.
    gs_docapv-land1 = ls_base-land1.
    gs_docapv-butxt = ls_base-butxt.
    gs_docapv-waers = ls_base-waers.

    " Taxes
    READ TABLE lt_bset_sum INTO ls_bsets
         WITH KEY bukrs = ls_base-bukrs
                  belnr = ls_base-belnr
                  gjahr = ls_base-gjahr
         BINARY SEARCH.
    IF sy-subrc = 0.
      gs_docapv-hwste = ls_bsets-hwste.
    ELSE.
      gs_docapv-hwste = 0.
    ENDIF.

    " Approval with binary search
    READ TABLE lt_appr INTO ls_ap
         WITH KEY bukrs = ls_base-bukrs
                  belnr = ls_base-belnr
                  gjahr = ls_base-gjahr
         BINARY SEARCH.
    IF sy-subrc = 0.
      gs_docapv-approved = ls_ap-approved.
      gs_docapv-usnam    = ls_ap-usnam.
      gs_docapv-erdat    = ls_ap-erdat.
      gs_docapv-erzet    = ls_ap-erzet.
    ELSE.
      CLEAR: gs_docapv-approved, gs_docapv-usnam, gs_docapv-erdat, gs_docapv-erzet.
    ENDIF.

    " Local convertion -> USD (compatible R/3)
    CALL FUNCTION 'CONVERT_TO_FOREIGN_CURRENCY'
      EXPORTING
        date             = gs_docapv-budat
        local_amount     = gs_docapv-dmbtr
        local_currency   = gs_docapv-waers
        foreign_currency = text-001
      IMPORTING
        foreign_amount   = lv_usd
      EXCEPTIONS
        no_rate_found    = 1
        overflow         = 2
        wrong_parameters = 3
        OTHERS           = 4.
    IF sy-subrc = 0.
      gs_docapv-monto_usd = lv_usd.
    ELSE.
      gs_docapv-monto_usd = 0.
    ENDIF.

    APPEND gs_docapv TO gt_docapv.

  ENDLOOP.

  gv_total = LINES( gt_docapv ).

ENDFORM.

*=======================================================================*
*  FORM paginate_data  -> Manual Pagination Implementation (non-direct support for SAP R/3)
*=======================================================================*
FORM paginate_data
  USING    iv_page_size TYPE i
           iv_page      TYPE i
  CHANGING ct_page_data TYPE TABLE.

  CLEAR ct_page_data.

  gv_index_ini = ( iv_page - 1 ) * iv_page_size + 1.
  IF gv_index_ini < 1.
    gv_index_ini = 1.
  ENDIF.

  gv_index_fin = iv_page * iv_page_size.

  LOOP AT gt_docapv INTO gs_docapv
       FROM gv_index_ini TO gv_index_fin.
    APPEND gs_docapv TO ct_page_data.
  ENDLOOP.

ENDFORM.

*=======================================================================*
*  FORM save_changes  -> UPSERT/DELETE on ZICC_FI_T_DOCAPV
*=======================================================================*
FORM save_changes .

  DATA: ls_row   TYPE ty_alv_docapv,
        ls_z     TYPE zicc_fi_t_docapv,
        lv_dummy TYPE zicc_fi_t_docapv-bukrs.

  LOOP AT gt_page_data INTO ls_row.

    IF ls_row-approved = 'X'.

      CLEAR ls_z.
      ls_z-bukrs    = ls_row-bukrs.
      ls_z-belnr    = ls_row-belnr.
      ls_z-gjahr    = ls_row-gjahr.
      ls_z-approved = 'X'.
      ls_z-usnam    = sy-uname.
      ls_z-erdat    = sy-datum.
      ls_z-erzet    = sy-uzeit.

      CLEAR lv_dummy.
      SELECT SINGLE bukrs
        INTO lv_dummy
        FROM zicc_fi_t_docapv
        WHERE bukrs = ls_z-bukrs
          AND belnr = ls_z-belnr
          AND gjahr = ls_z-gjahr.

      IF sy-subrc = 0.
        UPDATE zicc_fi_t_docapv FROM ls_z.
      ELSE.
        INSERT zicc_fi_t_docapv FROM ls_z.
      ENDIF.

    ELSE.
      " Uncheck checkbox control - remove it if exists
      DELETE FROM zicc_fi_t_docapv
       WHERE bukrs = ls_row-bukrs
         AND belnr = ls_row-belnr
         AND gjahr = ls_row-gjahr.
    ENDIF.

  ENDLOOP.

  COMMIT WORK.

ENDFORM.