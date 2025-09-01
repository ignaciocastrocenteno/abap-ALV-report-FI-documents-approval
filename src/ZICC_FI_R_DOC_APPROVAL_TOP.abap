************************************************************************
*  INCLUDE ZICC_FI_R_DOC_APPROVAL_TOP
************************************************************************

TABLES: zicc_fi_t_docapv.


CONSTANTS: c_usd  TYPE waers  VALUE 'USD'.

*=====================================================================
* ALV report structure - ty_alv_docapv (alineada con get_data y fieldcat)
*=====================================================================
TYPES: BEGIN OF ty_alv_docapv,
         " Z - Aprobación
         approved     TYPE zicc_fi_t_docapv-approved, " Checkbox

         " Clave documento
         bukrs        TYPE bkpf-bukrs,    " Sociedad
         belnr        TYPE bkpf-belnr,    " Nº Documento
         gjahr        TYPE bkpf-gjahr,    " Ejercicio

         " Datos de cabecera/posiciones
         blart        TYPE bkpf-blart,    " Clase de doc.
         budat        TYPE bkpf-budat,    " Fecha de contabilización
         lifnr        TYPE bseg-lifnr,    " Acreedor

         " Proveedor
         name1        TYPE lfa1-name1,    " Nombre proveedor
         land1        TYPE lfa1-land1,    " País / región

         " Importe y moneda
         waers        TYPE t001-waers,    " Moneda sociedad (local)
         dmbtr        TYPE bseg-dmbtr,    " Importe en moneda local
         hwste        TYPE bset-hwste,    " Impuesto (sumado)
         monto_usd    TYPE bapicurr-bapicurr, " Importe convertido a USD

         " Sociedad
         butxt        TYPE t001-butxt,    " Texto sociedad

         " Auditoría (Z)
         usnam        TYPE zicc_fi_t_docapv-usnam,
         erdat        TYPE zicc_fi_t_docapv-erdat,
         erzet        TYPE zicc_fi_t_docapv-erzet,
       END OF ty_alv_docapv.

" --- Utility types for file export
TYPES: ty_char60 TYPE c LENGTH 60.

" --- Internal tables and work areas
DATA: gt_docapv    TYPE STANDARD TABLE OF ty_alv_docapv,
      gs_docapv    TYPE ty_alv_docapv,
      gt_page_data TYPE STANDARD TABLE OF ty_alv_docapv,
      gs_page_data TYPE ty_alv_docapv.

" --- Pagination control variables
DATA: gv_total     TYPE i,  " Total of registers
      gv_index_ini TYPE i,  " Current index
      gv_index_fin TYPE i.   " Final index

" --- Global Field Catalog for ALV report exports
DATA gt_fieldcat TYPE lvc_t_fcat.