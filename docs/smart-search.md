# Búsqueda inteligente por contenido

Spotlight busca aplicaciones, archivos por nombre y acciones. Si escribes `?` delante, busca **dentro del texto** de tus documentos.

    ?presupuesto tipo:pdf en:informes antes:2025

## Uso

| Escribes | Qué hace |
|---|---|
| `?cafe` | Palabra en cualquier parte del texto (sin tildes: `cafe` encuentra `café`) |
| `?"año fiscal"` | Frase exacta |
| `?presupu*` | Prefijo. La última palabra ya se trata como prefijo |
| `?presupuesto -borrador` | Excluye documentos que contengan `borrador` |
| `?contrato tipo:pdf` | Solo PDF. Tipos: `pdf`, `word` (docx/odt), `documento` (+ md, txt...), `hoja` (xlsx/ods/csv), `presentacion`, `nota`, `texto`, `codigo`, `web` |
| `?contrato en:informes` | Solo en rutas que contengan `informes` |
| `?contrato antes:2025-06` / `despues:2025` | Por fecha de modificación (`AAAA`, `AAAA-MM` o `AAAA-MM-DD`) |
| `tipo:pdf` sin texto | Lista los PDF indexados, más recientes primero |

Los resultados aparecen en la sección «Contenido de documentos», con un fragmento del texto que encaja. Enter abre el archivo con la aplicación integrada.

## Qué se indexa

- **Carpetas:** Documentos, Escritorio y Descargas (y las que añadas en Ajustes > Búsqueda). Las carpetas `node_modules`, `venv`, `build`, `dist`... y los ficheros y carpetas ocultos (que empiezan por `.`) se saltan.
- **Formatos con contenido:** texto plano, Markdown, código fuente, CSV/TSV, JSON, HTML (sin `<script>` ni `<style>`), docx (cuerpo, cabeceras y pies), odt/ods/odp, xlsx (celdas, nombres de hoja), pptx y PDF.
- **Solo por nombre:** binarios, archivos ilegibles, archivos mayores del límite (5, 25 o 100 MB) y PDF si no está `pdftotext`.
- **Nombres:** `Facturación_2025.md` se indexa como «Facturación 2025 md», así que también se encuentra por nombre.

## Dónde está el índice y qué guarda

- Base de datos SQLite: `~/.cache/hyprintosh/index.db` (FTS5). **Contiene el texto de tus documentos**, por eso se puede borrar desde Ajustes > Búsqueda > Borrar índice.
- Se reindexa solo al arrancar (a los 20 s) y cada 15, 30 o 60 minutos. Solo procesa lo nuevo o cambiado.
- «Desde cero» vuelve a leer todo; útil tras actualizar el indexador.

## Piezas

| Pieza | Función |
|---|---|
| `scripts/hyprintosh-index.py` | Indexador y consulta (solo biblioteca estándar de Python y SQLite con FTS5) |
| `shell/services/SmartSearch.qml` | Servicio: lanza el indexador, lee el estado y guarda las carpetas |
| `shell/services/Spotlight.qml` | Prefijo `?`, debounce de 220 ms y resultados de la sección |
| `shell/modules/settings/pages/SmartSearchPage.qml` | Ajustes: activar, carpetas, estado, reindexar y borrar |
| `tests/search_index_test.py` | Pruebas del indexador |

Uso directo del indexador (sin la shell):

    python3 scripts/hyprintosh-index.py index --root ~/Documentos
    python3 scripts/hyprintosh-index.py query "presupuesto tipo:pdf"
    python3 scripts/hyprintosh-index.py status

## Dependencias

- `python3` con SQLite compilado con FTS5 (probado con Python 3.13 y SQLite 3.53; no se probó una versión anterior).
- `pdftotext` (paquete `poppler`): opcional, para leer PDF. Sin él, los PDF se encuentran por nombre y el estado de Ajustes lo indica.

## Pruebas

**Probado** (ejecutado en este equipo):

- `python3 tests/search_index_test.py`: 38 pruebas, con corpus generado por la propia prueba (txt, md, html, docx con cabecera, odt, xlsx con cadenas compartidas, en línea y nombre de hoja, pptx, PDF mínimo, binario, archivo oculto, `node_modules`). Cubre tildes, frase, prefijo, exclusión, filtros `tipo:`, `en:`, `antes:`, `despues:`, consultas con sintaxis rara, escapado del fragmento, alta, cambio, borrado, reindexado completo, límite de tamaño, ausencia de `pdftotext` y borrado del índice.
- Mutaciones: quitar el tokenizador sin tildes (`remove_diacritics 0`) y no borrar el contenido anterior al actualizar hacen fallar la prueba. Un borrado que no se registra también la hace fallar.
- `qmllint` sobre `SmartSearch.qml`, `SmartSearchPage.qml` y `Spotlight.qml`: sin errores de sintaxis. Quedan avisos de resolución de tipos de Quickshell (ruido del lint sin el entorno de Quickshell).

**No probado:**

- La interfaz de Quickshell: que `Process` pase bien los argumentos, el orden de arranque y el debounce, la página de Ajustes en pantalla y el aspecto de los resultados. Quickshell no está instalado aquí.
- Rendimiento con miles de archivos o con carpetas en red.
- Casos especiales: documentos con tablas complejas o cambios controlados (`w:delText` no se indexa, pero no se comprobó con un documento real de Word), PDF cifrados, PDF escaneados (sin texto; no hay OCR), xlsx con fórmulas o celdas combinadas.
- Resaltado HTML del fragmento: el resultado sale en texto plano en el subtítulo, porque `SpotlightWindow.qml` no pinta `snippet`.
