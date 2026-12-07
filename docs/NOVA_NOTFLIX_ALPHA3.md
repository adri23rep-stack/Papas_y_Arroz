# Catálogo de metadatos de Nova para Windows

Inicio, Descubrir y la búsqueda comparten un catálogo de películas y series. Cuando el proveedor de reproducción no tiene destacado, Inicio puede abrir la ficha del primer título del catálogo. Una ficha de descubrimiento solo ofrece información. Si la búsqueda también devuelve una entrada del proveedor con el mismo tipo e identificador IMDb, se conserva su ruta original.

Para probarlo sin cuentas, copia `docs/notflix_catalog.example.json` junto al ejecutable con el nombre `notflix_catalog.json` y actualiza Inicio. La muestra contiene dos títulos ficticios. Para añadir fuentes HTTPS que tengas permiso para consultar, crea junto al ejecutable `nova_catalog_sources.json` con este formato y sustituye el dominio de ejemplo.

```json
{"manifests":["https://catalogo.example.invalid/manifest.json"]}
```

El adaptador lee primero la copia local. Sin manifiestos configurados, sus solicitudes de red quedan desactivadas. Admite hasta tres manifiestos y cuatro catálogos por manifiesto, exige TLS válido y rechaza redirecciones. Solo lee metadatos. Los identificadores opacos quedan dentro de su fuente y tipo. Los campos de reproducción y las imágenes remotas del JSON se descartan. Las portadas y fondos existentes del proveedor de Nova siguen disponibles en sus tarjetas.

La referencia de Inicio es la vista Notflix del ZIP de Adri, con el hero, la fila y la tarjeta definidos en `NotflixBillboard.kt`, `NotflixHomeContent.kt` y `NotflixVisualSpec.kt`. El port conserva el hero adaptable al 72 % de la altura de la ventana de Nova. El margen de 34, la separación de 7 y la navegación vertical conservando la columna se expresan en unidades lógicas de Qt. La implementación usa los recursos propios de Nova. El ZIP de referencia contiene GPLv3 y avisos separados de tipografía e ilustraciones de proveedores.
