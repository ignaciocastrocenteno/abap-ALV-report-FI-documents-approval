*&---------------------------------------------------------------------*
*&  Include           ZICC_FI_R_DOC_APPROVAL_PF_ST
*&---------------------------------------------------------------------*

FORM zicc_fi_r_doc_approval_pf_st USING rt_extab TYPE slis_t_extab.
  SET PF-STATUS 'ZICC_STATUS_GUI_DOCA' EXCLUDING rt_extab.
ENDFORM.

"--- USER-COMMAND: Save, double-click action onto the register, XLS & TXT exporting functions and FB03 via custom button
FORM user_command USING    r_ucomm     LIKE sy-ucomm
                           rs_selfield TYPE slis_selfield.

  DATA: lo_grid  TYPE REF TO cl_gui_alv_grid,
        lt_rows  TYPE lvc_t_row,
        ls_row   TYPE lvc_s_row,
        lv_idx   TYPE i,
        ls_line  TYPE ty_alv_docapv.

  " Ensuring the editable table cells changes are taken, before reading the selection
  CALL FUNCTION 'GET_GLOBALS_FROM_SLVC_FULLSCR'
    IMPORTING
      e_grid = lo_grid.
  IF lo_grid IS BOUND.
    CALL METHOD lo_grid->check_changed_data.
  ENDIF.

  CASE r_ucomm.

    WHEN '&IC1'.  " Double-click: navigates to BELNR
      IF rs_selfield-fieldname = 'BELNR'.
        READ TABLE gt_page_data INDEX rs_selfield-tabindex INTO ls_line.
        IF sy-subrc = 0.
          SET PARAMETER ID 'BUK' FIELD ls_line-bukrs.
          SET PARAMETER ID 'BLN' FIELD ls_line-belnr.
          SET PARAMETER ID 'GJR' FIELD ls_line-gjahr.
          CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
        ENDIF.
      ENDIF.

    WHEN '&DATA_SAVE'.  " Checkboxes' values are stored in Z table
      PERFORM save_changes.
      MESSAGE text-009 TYPE 'S'.

    WHEN 'ZICC_XLS_E'. " Microsoft Excel file export (.xls)
      PERFORM export_to_excel.

    WHEN 'ZICC_TXT_E'. " Plain text file export (CSV)
      PERFORM export_to_txt.

    WHEN '&REFRESH'.   " Brought from standard SAP Status GUI
      PERFORM get_data.
      PERFORM paginate_data USING p_size p_page CHANGING gt_page_data.
      " Reinforce ALV report repainting
      IF lo_grid IS BOUND.
        CALL METHOD lo_grid->refresh_table_display.
      ENDIF.

    WHEN '%EX' OR '%CA'. " Return / Cancel commands
      LEAVE TO SCREEN 0.

    WHEN '%E' OR 'EXIT'.
      LEAVE PROGRAM.

  ENDCASE.

ENDFORM.