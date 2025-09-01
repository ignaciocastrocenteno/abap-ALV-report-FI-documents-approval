************************************************************************
* Programa : ZICC_FI_R_DOC_APPROVAL
* Descripción: Reporte ALV - Aprobación de Documentos FI
* Autor : Ignacio Castro Centeno (escuelita_7)
* Fecha : 14/08/2025
************************************************************************
REPORT ZICC_FI_R_DOC_APPROVAL.

INCLUDE ZICC_FI_R_DOC_APPROVAL_TOP. "TYPES definition + global DATA & Constants
INCLUDE ZICC_FI_R_DOC_APPROVAL_SEL. " User's selection-screen
INCLUDE ZICC_FI_R_DOC_APPROVAL_DAO. " Data Access Object, DB queries and pagination
INCLUDE ZICC_FI_R_DOC_APPROVAL_UI.  " ALV report, fieldcat, file exporting and helper functions
INCLUDE ZICC_FI_R_DOC_APPROVAL_PF_ST. " pf_status & user_command

* INCLUDE ZICC_FI_R_DOC_APPROVAL_F01 ------------> refactored FORM routines into *_DAO and *_UI

START-OF-SELECTION.

  PERFORM get_data.  " Bringing all the filtered registers

  IF gv_total = 0.
    MESSAGE text-010
        TYPE 'I'.
    EXIT.
  ENDIF.

*--- Calc and show initial page
  PERFORM paginate_data
    USING    p_size
             p_page
    CHANGING gt_page_data.

  PERFORM display_alv USING gt_page_data.