# Guion provisional de sustentación — Diego Toro

Duración sugerida: 3–5 minutos, ajustar al tiempo asignado por el grupo.

## 1. Rol (30 s)

Mi responsabilidad fue datos, calidad y documentación. Organicé la estructura de datos existente, preparé registros de prueba y diseñé la estrategia para verificar el funcionamiento de la mesa de ayuda.

## 2. Datos (45 s)

Documenté tablas, relaciones y restricciones. Preparé 25 tickets adicionales para completar los 30 previstos y siete soluciones para completar diez. Los tickets incluyen categorías, prioridades, estados y tiempos variados para evaluar el SLA. Son datos sintéticos, no solicitudes reales.

## 3. Indicadores (45 s)

Preparé consultas SQL para promedio de primera respuesta, cumplimiento SLA, distribución por categoría y resolución mediante conocimiento. Los SLA son 4, 24 y 72 horas según prioridad. También incluí alertas y controles de calidad. Explicar denominador del SLA y que una consulta KB no implica resolución.

## 4. Calidad y demostración (60–90 s)

Diseñé 42 casos para datos, n8n, agente, SLA, indicadores, MCP y seguridad. Mostrar matriz. Una vez ejecutados, mostrar evidencia real del correo con radicado, clasificación hardware/alta, solución conocida y consulta Claude de altas próximas al SLA. Mostrar protección de contraseña y rechazo de cierre de alta. No afirmar que pasan hasta verificarlos.

## 5. Cierre (30 s)

Presentar resultados reales, defectos corregidos y limitaciones después de integrar. Mientras estén pendientes, decir: la preparación está terminada y falta validar el sistema integrado.

## Preguntas posibles

- ¿Por qué datos sintéticos? Para reproducir escenarios sin exponer empleados reales.
- ¿Cómo se calcula SLA? Comparar fecha de cierre con fecha de creación más plazo; activos vencidos incumplen y vigentes no se evalúan en nuestro KPI.
- ¿Cómo evita duplicados? Scripts complementarios verifican radicados o títulos; deduplicación de entrada debe validarse aparte.
- ¿Qué diferencia hay entre prueba y resultado? La matriz define lo esperado; el registro contiene lo observado y evidencia.
- ¿Qué hace MCP? Expone herramientas para operar y consultar tickets desde Claude; no sustituye por sí mismo el agente de clasificación.
- ¿Qué ocurre con contraseñas? Escalamiento a técnico sin divulgar credenciales.
- ¿Qué falta? Ejecutar SQL y pruebas integradas, corregir hallazgos y actualizar documentación.

## Video

Mostrar rama y archivos, explicar modelo, ejecutar consultas en ambiente de pruebas, mostrar flujo y evidencias reales, concluir con resultados verificados. Coordinar grabación con el grupo y ocultar credenciales. No grabar una demostración ficticia como si fuera real.
