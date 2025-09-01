*&---------------------------------------------------------------------*
*&  Include           ZICC_FI_R_DOC_APPROVAL_SEL
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK block_1 WITH FRAME TITLE text-001.
  SELECT-OPTIONS:
    so_bukrs FOR zicc_fi_t_docapv-bukrs,
    so_belnr FOR zicc_fi_t_docapv-belnr,
    so_gjahr FOR zicc_fi_t_docapv-gjahr.

  PARAMETERS:
    p_page TYPE i DEFAULT 1 OBLIGATORY, " Page to show
    p_size TYPE i DEFAULT 20 OBLIGATORY. " Setting pagination limit for the operation
SELECTION-SCREEN END OF BLOCK block_1.

 "----------------------------------------------
  " Mininum validations to keep the program's performance while querying the transparent table
  "----------------------------------------------
AT SELECTION-SCREEN.
  IF so_bukrs[] IS INITIAL AND so_gjahr[] IS INITIAL AND so_belnr[] IS INITIAL.
    MESSAGE e398(00) WITH text-002.
  ENDIF.