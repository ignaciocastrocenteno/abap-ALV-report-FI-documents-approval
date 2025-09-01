*&---------------------------------------------------------------------*
*&  Include           ZICC_FI_R_DOC_APPROVAL_UI
*&---------------------------------------------------------------------*

*=======================================================================*
*  FORM display_alv  -> Showing the data within the ALV report (type: REUSE_ALV_GRID_DISPLAY_LVC)
*=======================================================================*
FORM display_alv USING pt_data TYPE TABLE.

  DATA: ls_layo  TYPE lvc_s_layo,
        ls       TYPE lvc_s_fcat,
        lv_repid TYPE sy-repid,
        lt_events TYPE slis_t_event.  " <<-- NUEVO

  lv_repid = sy-repid.
  CLEAR gt_fieldcat.

  PERFORM add_fieldcat USING 'APPROVED'   'Flag de Aprobación'  'CHAR'  1  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'BUKRS'      'Sociedad'            'CHAR'  4  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'BELNR'      'N° documento'        'CHAR' 10  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'GJAHR'      'Ejercicio'           'NUMC'  4  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'BLART'      'Clase Doc.'          'CHAR'  2  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'LIFNR'      'Acreedor'            'CHAR' 10  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'NAME1'      'Nombre Proveedor'    'CHAR' 35  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'LAND1'      'País/Región'         'CHAR'  3  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'WAERS'      'Moneda Local'        'CUKY'  5  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'DMBTR'      'Importe LC'          'CURR' 15 'WAERS'   CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'MONTO_USD'  'Importe USD'         'CURR' 15 ''        CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'HWSTE'      'Impuesto LC'         'CURR' 15 'WAERS'   CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'BUTXT'      'Nombre de Sociedad'  'CHAR' 25 ''        CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'USNAM'      'Usuario Aprobador'   'CHAR' 12 ''        CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'ERDAT'      'Fecha de Aprobación' 'DATS'  8  ''       CHANGING gt_fieldcat.
  PERFORM add_fieldcat USING 'ERZET'      'Hora de Aprobación'  'TIMS'  6  ''       CHANGING gt_fieldcat.

  READ TABLE gt_fieldcat INTO ls WITH KEY fieldname = 'APPROVED'.
  IF sy-subrc = 0.
    ls-checkbox  = 'X'.
    ls-edit      = 'X'.
    ls-outputlen = 1.
    MODIFY gt_fieldcat FROM ls INDEX sy-tabix.
  ENDIF.

  READ TABLE gt_fieldcat INTO ls WITH KEY fieldname = 'BELNR'.
  IF sy-subrc = 0.
    " double-click action ---> executes the transaction 'FB03', display the information related to the selected accounting document
    ls-hotspot = 'X'.
    MODIFY gt_fieldcat FROM ls INDEX sy-tabix.
  ENDIF.

  LOOP AT gt_fieldcat INTO ls WHERE fieldname = 'DMBTR'
                                 OR fieldname = 'MONTO_USD'
                                 OR fieldname = 'HWSTE'.
    ls-do_sum = 'X'.
    MODIFY gt_fieldcat FROM ls INDEX sy-tabix.
  ENDLOOP.

  LOOP AT gt_fieldcat INTO ls.
    IF ls-fieldname = 'BUKRS' OR ls-fieldname = 'BELNR' OR ls-fieldname = 'GJAHR'.
      ls-key = 'X'.
      MODIFY gt_fieldcat FROM ls INDEX sy-tabix.
    ENDIF.
  ENDLOOP.

  " Classic LVC report layout
  CLEAR ls_layo.
  ls_layo-zebra      = 'X'.
  ls_layo-edit       = 'X'.
  ls_layo-cwidth_opt = 'X'.

  " --- Registrar evento DATA_CHANGED para actualizar en vivo (NUEVO)
  PERFORM add_event USING 'DATA_CHANGED' 'ALV_DATA_CHANGED' CHANGING lt_events.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
    EXPORTING
      i_callback_program       = lv_repid
      i_callback_pf_status_set = 'ZICC_FI_R_DOC_APPROVAL_PF_ST'
      i_callback_user_command  = 'USER_COMMAND'
      is_layout_lvc            = ls_layo
      it_fieldcat_lvc          = gt_fieldcat
      it_events                = lt_events           " <<-- NUEVO
    TABLES
      t_outtab                 = pt_data "gt_page_data
    EXCEPTIONS
      program_error            = 1
      OTHERS                   = 2.

ENDFORM.

*=======================================================================*
*  FORM add_fieldcat  -> Adds a new field to the LVC catalog
*=======================================================================*
FORM add_fieldcat
  USING    iv_fieldname TYPE lvc_fname
           iv_coltext   TYPE scrtext_l
           iv_datatype  TYPE data_type
           iv_outputlen TYPE i
           iv_ref_field TYPE dfies-fieldname
  CHANGING ct_fieldcat  TYPE lvc_t_fcat.

  DATA: ls_fieldcat TYPE lvc_s_fcat.

  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname = iv_fieldname.
  ls_fieldcat-coltext   = iv_coltext.
  ls_fieldcat-datatype  = iv_datatype.
  ls_fieldcat-outputlen = iv_outputlen.

  IF iv_ref_field IS NOT INITIAL.
    ls_fieldcat-ref_field = iv_ref_field.
  ENDIF.

  APPEND ls_fieldcat TO ct_fieldcat.

ENDFORM.

*=======================================================================*
* Helper: textual header from the Fieldcat (in ALV order)
*=======================================================================*
FORM build_header_from_fieldcat
  USING    iv_sep    TYPE c
  CHANGING cv_header TYPE string.

  DATA: ls TYPE lvc_s_fcat,
        lv_text TYPE string.

  CLEAR cv_header.
  LOOP AT gt_fieldcat INTO ls.
    " Pick the best text possible
    IF ls-coltext IS NOT INITIAL.
      lv_text = ls-coltext.
    ELSEIF ls-scrtext_l IS NOT INITIAL.
      lv_text = ls-scrtext_l.
    ELSE.
      lv_text = ls-fieldname.
    ENDIF.

    IF cv_header IS INITIAL.
      cv_header = lv_text.
    ELSE.
      CONCATENATE cv_header lv_text INTO cv_header SEPARATED BY iv_sep.
    ENDIF.
  ENDLOOP.

ENDFORM.

*=======================================================================*
* Helper: value to text according to FieldName (R/3 compatible)
*  - CURR with currency (WAERS) and USD for MONTO_USD
*  - DATS/TIMS/others: WRITE to CHAR and then to STRING
*=======================================================================*
FORM field_value_to_string
  USING    is_fcat  TYPE lvc_s_fcat
           is_line  TYPE ty_alv_docapv
  CHANGING cv_value TYPE ty_char60.

  DATA: lv_curr TYPE c LENGTH 5,
        lv_char TYPE ty_char60.  " buffer char-like while executing WRITE

  CLEAR: cv_value, lv_char, lv_curr.

  CASE is_fcat-fieldname.

    WHEN 'APPROVED'.
      lv_char = is_line-approved.

    WHEN 'BUKRS'.
      lv_char = is_line-bukrs.

    WHEN 'BELNR'.
      lv_char = is_line-belnr.

    WHEN 'GJAHR'.
      WRITE is_line-gjahr TO lv_char.

    WHEN 'BLART'.
      lv_char = is_line-blart.

    WHEN 'LIFNR'.
      lv_char = is_line-lifnr.

    WHEN 'NAME1'.
      lv_char = is_line-name1.

    WHEN 'LAND1'.
      lv_char = is_line-land1.

    WHEN 'WAERS'.
      lv_char = is_line-waers.

    WHEN 'DMBTR'.
      lv_curr = is_line-waers.
      IF lv_curr IS INITIAL.
        WRITE is_line-dmbtr TO lv_char.
      ELSE.
        WRITE is_line-dmbtr TO lv_char CURRENCY lv_curr.
      ENDIF.

    WHEN 'MONTO_USD'.
      WRITE is_line-monto_usd TO lv_char CURRENCY 'USD'.

    WHEN 'HWSTE'.
      lv_curr = is_line-waers.
      IF lv_curr IS INITIAL.
        WRITE is_line-hwste TO lv_char.
      ELSE.
        WRITE is_line-hwste TO lv_char CURRENCY lv_curr.
      ENDIF.

    WHEN 'BUTXT'.
      lv_char = is_line-butxt.

    WHEN 'USNAM'.
      lv_char = is_line-usnam.

    WHEN 'ERDAT'.
      WRITE is_line-erdat TO lv_char.

    WHEN 'ERZET'.
      WRITE is_line-erzet TO lv_char.

    WHEN OTHERS.
      CLEAR lv_char.

  ENDCASE.

  cv_value = lv_char.

ENDFORM.

*=======================================================================*
* Helper: sanitize a cell for a given separator (TAB or ;)
*  - Removes internal CRLF / LF / TAB
*  - Escapes double quotes
*  - If it contains the separator, wraps it in quotes
*=======================================================================*
FORM sanitize_cell
  USING    iv_sep    TYPE c
  CHANGING cv_value  TYPE string.

  DATA: lv_str  TYPE string,
        lv_tab  TYPE c VALUE cl_abap_char_utilities=>horizontal_tab,
        lv_crlf TYPE string.

  lv_str  = cv_value.
  lv_crlf = cl_abap_char_utilities=>cr_lf.

  " Removing CRLF (2 chars), right after LF y TAB
  REPLACE ALL OCCURRENCES OF lv_crlf                         IN lv_str WITH space.
  REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_str WITH space.
  REPLACE ALL OCCURRENCES OF lv_tab                          IN lv_str WITH space.

  " Casting doble-quotes when appear
  REPLACE ALL OCCURRENCES OF '"' IN lv_str WITH '""'.

  " If contains the separator, wrap it between single quotes
  IF lv_str CS iv_sep.
    CONCATENATE '"' lv_str '"' INTO lv_str.
  ENDIF.

  cv_value = lv_str.

ENDFORM.

*=======================================================================*
*  Helper: agrega un evento (REUSE_ALV_* -> slis_t_event)
*=======================================================================*
FORM add_event
  USING    iv_eventname TYPE slis_alv_event-name
           iv_formname  TYPE slis_alv_event-form
  CHANGING ct_events    TYPE slis_t_event.

  DATA ls_event TYPE slis_alv_event.

  CLEAR ls_event.
  ls_event-name = iv_eventname.
  ls_event-form = iv_formname.
  APPEND ls_event TO ct_events.

ENDFORM.

*=======================================================================*
*  FORM export_to_excel  -> .XLS (tab-delimited) using dynamic fieldcat
*    - Fix: if the FIRST column is empty, force "" so that
*      Excel does not ignore the initial TAB and does not shift columns.
*=======================================================================*
FORM export_to_excel .

  DATA: lv_filename TYPE string,
        lv_path     TYPE string,
        lv_fullpath TYPE string.

  DATA: lt_xls   TYPE STANDARD TABLE OF string,
        lv_line  TYPE string,
        lv_cell  TYPE ty_char60,
        lv_cell_s TYPE string.

  DATA: ls_line TYPE ty_alv_docapv,
        ls_fc   TYPE lvc_s_fcat,
        lv_idx  TYPE i.

  CONSTANTS: c_tab TYPE c VALUE cl_abap_char_utilities=>horizontal_tab.

  IF gt_page_data IS INITIAL.
    MESSAGE text-003 TYPE 'I'.
    RETURN.
  ENDIF.

  " Header from field catalog (in ALV order)
  PERFORM build_header_from_fieldcat USING c_tab CHANGING lv_line.
  APPEND lv_line TO lt_xls.

  " Rows
  LOOP AT gt_page_data INTO ls_line.
    CLEAR: lv_line, lv_idx.
    LOOP AT gt_fieldcat INTO ls_fc.
      lv_idx = lv_idx + 1.

      CLEAR: lv_cell, lv_cell_s.
      PERFORM field_value_to_string USING ls_fc ls_line CHANGING lv_cell.
      lv_cell_s = lv_cell.

     " Header from fieldcat (in ALV order)
      IF lv_idx = 1 AND lv_cell_s IS INITIAL.
        lv_cell_s = '""'.   " represent explicit empty value (do not sanitize)
      ELSE.
       " sanitize (remove CR/LF/TAB, duplicate quotes, etc.)
        PERFORM sanitize_cell USING c_tab CHANGING lv_cell_s.
      ENDIF.

      IF lv_line IS INITIAL.
        lv_line = lv_cell_s.
      ELSE.
        CONCATENATE lv_line lv_cell_s INTO lv_line SEPARATED BY c_tab.
      ENDIF.
    ENDLOOP.
    APPEND lv_line TO lt_xls.
  ENDLOOP.

  " Saving dialoag when exporting
  CALL METHOD cl_gui_frontend_services=>file_save_dialog
    EXPORTING
      window_title      = 'Save As - Excel File (compatibility mode)'
      default_extension = 'xls'
      default_file_name = 'accounting-documents-approvals.xls'
    CHANGING
      filename          = lv_filename
      path              = lv_path
      fullpath          = lv_fullpath
    EXCEPTIONS
      cntl_error             = 1
      error_no_gui           = 2
      not_supported_by_gui   = 3
      OTHERS                 = 4.
  IF sy-subrc <> 0 OR lv_fullpath IS INITIAL.
    MESSAGE text-004 TYPE 'S'.
    RETURN.
  ENDIF.

  CALL FUNCTION 'GUI_DOWNLOAD'
    EXPORTING
      filename = lv_fullpath
      filetype = 'ASC'
    TABLES
      data_tab = lt_xls
    EXCEPTIONS
      OTHERS   = 1.
  IF sy-subrc = 0.
    MESSAGE text-005 TYPE 'S'.
  ELSE.
    MESSAGE text-006 TYPE 'E'.
  ENDIF.

ENDFORM.

*=======================================================================*
*  FORM export_to_txt  -> .TXT (CSV ;) using dynamic field catalog
*    - Fix: if the FIRST column is empty, force "" so that
*      Excel does not lose the first cell (keeps the column count).
*=======================================================================*
FORM export_to_txt .

  DATA: lv_filename TYPE string,
        lv_path     TYPE string,
        lv_fullpath TYPE string.

  DATA: lt_csv   TYPE STANDARD TABLE OF string,
        lv_line  TYPE string,
        lv_cell  TYPE ty_char60,
        lv_cell_s TYPE string.

  DATA: ls_line TYPE ty_alv_docapv,
        ls_fc   TYPE lvc_s_fcat,
        lv_idx  TYPE i.

  CONSTANTS: c_sep TYPE c VALUE ';'.

  IF gt_page_data IS INITIAL.
    MESSAGE text-003 TYPE 'I'.
    RETURN.
  ENDIF.

  " Header from fieldcat
  PERFORM build_header_from_fieldcat USING c_sep CHANGING lv_line.
  APPEND lv_line TO lt_csv.

  " Rows
  LOOP AT gt_page_data INTO ls_line.
    CLEAR: lv_line, lv_idx.
    LOOP AT gt_fieldcat INTO ls_fc.
      lv_idx = lv_idx + 1.

      CLEAR: lv_cell, lv_cell_s.
      PERFORM field_value_to_string USING ls_fc ls_line CHANGING lv_cell.
      lv_cell_s = lv_cell.

      " ---- Critical fix for the FIRST empty column
      IF lv_idx = 1 AND lv_cell_s IS INITIAL.
        lv_cell_s = '""'.   " represent explicit empty value (do not sanitize)
      ELSE.
        " sanitize (remove CR/LF/TAB, duplicate quotes, etc.)
        PERFORM sanitize_cell USING c_sep CHANGING lv_cell_s.
      ENDIF.

      IF lv_line IS INITIAL.
        lv_line = lv_cell_s.
      ELSE.
        CONCATENATE lv_line lv_cell_s INTO lv_line SEPARATED BY c_sep.
      ENDIF.
    ENDLOOP.
    APPEND lv_line TO lt_csv.
  ENDLOOP.

  " Saving dialoag when exporting
  CALL METHOD cl_gui_frontend_services=>file_save_dialog
    EXPORTING
      window_title      = 'Save As - Text File (CSV format)'
      default_extension = 'txt'
      default_file_name = 'accounting-documents-approvals.txt'
    CHANGING
      filename          = lv_filename
      path              = lv_path
      fullpath          = lv_fullpath
    EXCEPTIONS
      cntl_error             = 1
      error_no_gui           = 2
      not_supported_by_gui   = 3
      OTHERS                 = 4.
  IF sy-subrc <> 0 OR lv_fullpath IS INITIAL.
    MESSAGE text-004 TYPE 'S'.
    RETURN.
  ENDIF.

  CALL FUNCTION 'GUI_DOWNLOAD'
    EXPORTING
      filename = lv_fullpath
      filetype = 'ASC'
    TABLES
      data_tab = lt_csv
    EXCEPTIONS
      OTHERS   = 1.
  IF sy-subrc = 0.
    MESSAGE text-007 TYPE 'S'.
  ELSE.
    MESSAGE text-008 TYPE 'E'.
  ENDIF.

ENDFORM.

*=======================================================================*
*  EVENTO: DATA_CHANGED -> Actualiza Z en caliente y refresca celdas
*=======================================================================*
FORM alv_data_changed USING er_data_changed TYPE REF TO cl_alv_changed_data_protocol.

  DATA: ls_mod   TYPE lvc_s_modi,
        ls_row   TYPE ty_alv_docapv,
        lv_idx   TYPE i,
        lv_val   TYPE c LENGTH 1,
        lo_grid  TYPE REF TO cl_gui_alv_grid.

  " Por cada celda modificada de la columna APPROVED...
  LOOP AT er_data_changed->mt_mod_cells INTO ls_mod
       WHERE fieldname = 'APPROVED'.

    CLEAR lv_val.
    lv_val = ls_mod-value.         " 'X' o espacio
    lv_idx = ls_mod-row_id.        " índice visible en la grilla

    READ TABLE gt_page_data INTO ls_row INDEX lv_idx.
    IF sy-subrc <> 0.
      CONTINUE.
    ENDIF.

    " --- Persistencia inmediata en ZICC_FI_T_DOCAPV
    IF lv_val = 'X'.
      " UPSERT
      DATA(ls_z) = VALUE zicc_fi_t_docapv(
          bukrs    = ls_row-bukrs
          belnr    = ls_row-belnr
          gjahr    = ls_row-gjahr
          approved = 'X'
          usnam    = sy-uname
          erdat    = sy-datum
          erzet    = sy-uzeit ).

      DATA(lv_exists) = VALUE zicc_fi_t_docapv-bukrs( ).
      SELECT SINGLE bukrs INTO lv_exists
        FROM zicc_fi_t_docapv
        WHERE bukrs = ls_z-bukrs
          AND belnr = ls_z-belnr
          AND gjahr = ls_z-gjahr.

      IF sy-subrc = 0.
        UPDATE zicc_fi_t_docapv FROM ls_z.
      ELSE.
        INSERT zicc_fi_t_docapv FROM ls_z.
      ENDIF.

      " --- Actualizar la línea en memoria
      ls_row-approved = 'X'.
      ls_row-usnam    = sy-uname.
      ls_row-erdat    = sy-datum.
      ls_row-erzet    = sy-uzeit.
      MODIFY gt_page_data FROM ls_row INDEX lv_idx.

      " --- Reflejar en la grilla sin salir
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'APPROVED'
                                    i_value     = 'X' ).
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'USNAM'
                                    i_value     = sy-uname ).
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'ERDAT'
                                    i_value     = |{ sy-datum }| ).
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'ERZET'
                                    i_value     = |{ sy-uzeit }| ).

    ELSE.
      " DELETE si se destilda
      DELETE FROM zicc_fi_t_docapv
       WHERE bukrs = ls_row-bukrs
         AND belnr = ls_row-belnr
         AND gjahr = ls_row-gjahr.

      " Limpiar en memoria
      CLEAR: ls_row-approved, ls_row-usnam, ls_row-erdat, ls_row-erzet.
      MODIFY gt_page_data FROM ls_row INDEX lv_idx.

      " Reflejar en celdas
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'APPROVED'
                                    i_value     = '' ).
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'USNAM'
                                    i_value     = '' ).
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'ERDAT'
                                    i_value     = '' ).
      er_data_changed->modify_cell( i_row_id    = lv_idx
                                    i_fieldname = 'ERZET'
                                    i_value     = '' ).
    ENDIF.

  ENDLOOP.

  COMMIT WORK.

  " Reforzar repaint (opcional pero recomendado)
  CALL FUNCTION 'GET_GLOBALS_FROM_SLVC_FULLSCR'
    IMPORTING
      e_grid = lo_grid.
  IF lo_grid IS BOUND.
    CALL METHOD lo_grid->refresh_table_display.
  ENDIF.

ENDFORM.