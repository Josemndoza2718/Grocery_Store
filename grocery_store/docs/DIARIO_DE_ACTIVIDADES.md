# Diario de actividades — Grocery Store

> Registro vivo de todo lo que falta, lo que se está haciendo y lo que ya se
> terminó. **Se actualiza con cada tarea**: al empezarla, al terminar cada
> paso importante y al fusionarla en `main`.
>
> Última actualización: **2027-01-01**

---

## Cómo se usa este diario

**Estados**

| Estado | Significado |
|---|---|
| 📋 Por hacer | Aprobada, aún sin empezar. Ordenadas por prioridad. |
| 🔄 Haciendo | En desarrollo (rama abierta). Idealmente solo una a la vez. |
| 🧪 En pruebas | Implementada; falta la prueba en dispositivo o la fusión del PR. |
| ⏸️ Pospuesta / bloqueada | Se hará más adelante o depende de algo externo. |
| ✅ Finalizada | Probada en dispositivo y fusionada en `main`. |

**Prioridad:** 🔴 alta · 🟡 media · 🟢 baja.
**Tamaño:** S (horas) · M (1–2 días) · L (varios días).

**Flujo de cada tarea**
1. Se pasa a 🔄 *Haciendo* y se crea una rama desde `main` (`feature/…` o `fix/…`).
2. Se implementa con pruebas (`flutter test`; reglas en `firestore-tests/` si cambian).
3. Si cambian las reglas de Firestore, se publican **solo con permiso explícito**.
4. Se genera el APK y se prueba en dispositivo → 🧪 *En pruebas*.
5. PR hacia `main`; al fusionarlo → ✅ *Finalizada* (con fecha y número de PR)
   y una entrada en la [bitácora](#bitácora).

---

## Tablero

| Estado | Tareas |
|---|---|
| 🔄 Haciendo | — |
| 🧪 En pruebas | — |
| 📋 Por hacer | ACT-01 · ACT-02 · ACT-03 · ACT-04 · ACT-07 |
| ⏸️ Pospuestas / bloqueadas | ACT-05 · ACT-06 |
| ✅ Finalizadas | 9 (ver [Finalizadas](#-finalizadas)) |

---

## 🔄 Haciendo

_Nada en curso._

---

## 🧪 En pruebas

_Nada pendiente de prueba._

---

## 📋 Por hacer

### ACT-01 · Compartir el carrito desde su tarjeta
🔴 Alta · Tamaño S–M · Solicitada el 2027-01-01

**Objetivo.** Poder enviar a un cliente el estado actual de **su carrito**
(productos, cantidades y total) directamente desde la tarjeta del carrito,
sin pasar por la pantalla de factura.

**Situación actual.** El botón **"Enviar factura"** está en la pestaña
**Factura** (`lib/ui/views/check/check_page.dart`) — confirmado por el
usuario el 2027-01-01. Captura la factura como imagen (`screenshot`) y la
comparte con `share_plus`. Solo sirve para el carrito que se preparó para
cobrar.

> Nota: el título que muestra esa pestaña es "Historial de ventas"
> (`lbl_check` en `es.json`), igual que la pantalla del historial. Es un
> error de texto: debería decir "Factura".

**Alcance.**
- [ ] Nuevo botón **"Compartir carrito"** en cada tarjeta de
      `lib/ui/views/cart/widgets/shop_list_widget.dart` (junto a
      "Borrar carrito" y "Pagar").
- [ ] Genera la misma imagen de resumen que la factura (cliente, productos,
      cantidades, precios en $ y Bs, total) y abre el menú de compartir.
- [ ] Reutilizar el widget de la factura (`CheckWidget`) o extraer uno común
      para que ambas imágenes se vean igual.
- [ ] Decidir qué pasa con el botón actual "Enviar factura" (ver preguntas).
- [ ] Corregir el título de la pestaña Factura (`lbl_check`: "Historial de
      ventas" → "Factura").

**Criterios de aceptación.**
- Desde cualquier carrito se comparte su estado actual sin cobrarlo.
- La imagen refleja las cantidades recién editadas (aunque aún no se hayan
  guardado en Firestore).
- Funciona para dueño y empleado.

**Preguntas abiertas.**
- ¿El botón "Enviar factura" de la pestaña de factura **se elimina** o se
  mantiene además del nuevo?
- ¿La imagen del carrito lleva IVA, descuento y delivery, o solo subtotal?

---

### ACT-02 · Tasas de cambio automáticas (BCV USD/EUR + USDT Binance)
🔴 Alta · Tamaño M–L · Solicitada el 2027-01-01

**Objetivo.** Dejar de escribir la tasa a mano: la app consulta las tasas del
día, **sugiere** una (promedio) y el dueño la acepta o la edita.

**Situación actual.** La tasa se escribe a mano en el inicio
(`home_dashboard.dart`, "Tasa de moneda en uso") y se guarda en la tienda
(`stores/{id}.exchangeRate`). Solo el dueño puede cambiarla.

**Alcance.**
- [ ] **Investigar fuentes** (primer paso, antes de programar):
  - Tasa oficial **BCV** de USD y EUR. El BCV no publica, que sepamos, una API
    oficial; hay que evaluar alternativas (lectura de su web, servicios
    comunitarios que la exponen) y comprobar **que sean gratuitas, estables,
    por HTTPS y sin clave privada** embebida en la app.
  - Tasa **USDT/VES de Binance P2P** (endpoint público no documentado:
    verificar condiciones de uso y estabilidad).
  - Documentar aquí la fuente elegida, su formato y su límite de peticiones.
- [ ] Servicio `ExchangeRateService` con las tres tasas, fecha/hora de
      actualización y manejo de errores (sin conexión, fuente caída).
- [ ] Sugerencia: promedio de las tasas disponibles (definir si USD-BCV y
      USDT o las tres; el EUR no es comparable directamente con el dólar).
- [ ] UI en el inicio: tarjetas con cada tasa, la sugerida destacada y
      botón "Usar esta"; edición manual como hoy.
- [ ] Caché de la última consulta para no consultar en cada apertura.
- [ ] Si todas las fuentes fallan: mantener la tasa actual y la edición manual.

**Criterios de aceptación.**
- El dueño ve las tasas del día con su hora de actualización.
- Puede aplicar la sugerida con un toque o escribir otra.
- La app funciona igual si las fuentes no responden.

**Notas técnicas / riesgos.**
- Sin plan Blaze no hay Cloud Functions: las consultas salen **desde el
  teléfono**. Cada dispositivo consulta por su cuenta (cuidar límites).
- Las fuentes no oficiales pueden cambiar sin aviso: aislar cada una en su
  propio adaptador para cambiarla sin tocar el resto.

**Preguntas abiertas.**
- ¿El promedio incluye el EUR? (Recomendación: no; mostrarlo solo como
  referencia.)
- ¿Los empleados ven las tasas o solo la que aplicó el dueño?

---

### ACT-03 · Interfaces separadas para dueño y empleado
🟡 Media · Tamaño L · Solicitada el 2027-01-01

**Objetivo.** Que cada rol tenga una interfaz pensada para su trabajo, en
lugar de un único dashboard que oculta botones según el rol.

**Situación actual.** Un solo `HomeDashboard`
(`lib/ui/views/home/widgets/home_dashboard.dart`) y la misma navegación
inferior para ambos; los permisos se aplican ocultando acciones
(`AppSession.canManageProducts`, etc.) y en las reglas de Firestore.

**Alcance (a definir con el diseño).**
- [ ] Definir qué ve y hace cada rol en cada pantalla (inicio, carritos,
      factura, historial, ajustes).
- [ ] Diseño: hay un proyecto de referencia en Stitch ("OmniStock POS").
- [ ] Navegación y pantallas propias por rol.
- [ ] Mantener las reglas de Firestore como garantía de seguridad.

**Dependencias.** Conviene hacerla **antes o junto con ACT-04**, porque la
analítica será parte de la interfaz del dueño.

**Preguntas abiertas.**
- ¿Qué pantallas concretas quiere cada rol? ¿Se usa el diseño de Stitch?

---

### ACT-04 · Analítica para el dueño
🟡 Media · Tamaño L · Solicitada el 2027-01-01

**Objetivo.** Ayudar al dueño a decidir: qué productos se venden más, cómo
rinde cada vendedor y cuál debería ser su meta de ganancias del mes.

**Datos disponibles hoy.** Cada venta (`stores/{id}/sales`) guarda
productos, cantidades, precios, total, IVA, descuento, delivery, tasa,
vendedor (`soldBy`, `soldByName`) y fecha.

**Alcance.**
- [ ] **Productos más vendidos**: ranking por unidades y por ingresos, por
      período (semana, mes), y productos sin ventas.
- [ ] **Desempeño de vendedores**: ventas, ingresos y ticket promedio por
      vendedor y período.
- [ ] **Meta de ganancias del mes**: propuesta basada en el histórico
      (p. ej. promedio de meses anteriores + un porcentaje de crecimiento),
      editable, y su avance en el mes actual.
- [ ] Pantalla de analítica (solo dueño) con gráficos simples.

**Bloqueo importante.** Para hablar de **ganancia** (y no solo de ventas)
hace falta el **costo** de cada producto, que hoy no se guarda:
- [ ] Añadir campo "costo" al producto (formulario y reglas).
- [ ] Guardar el costo en cada venta en el momento de vender (el costo puede
      cambiar después).
- Las ventas anteriores a este cambio solo tendrán ingresos, no ganancia.

**Notas técnicas.**
- Calcular en el teléfono leyendo las ventas del período; si el volumen
  crece, pasar a resúmenes mensuales precalculados.
- Tener en cuenta el coste de lecturas de Firestore (plan gratuito).

**Preguntas abiertas.**
- ¿La meta de ganancias la propone la app, la fija el dueño, o ambas?
- ¿En qué moneda se muestran los reportes ($, Bs o ambas)?

---

### ACT-07 · Limpieza técnica del repositorio
🟢 Baja · Tamaño S

- [ ] Sacar de git los archivos de compilación subidos por error:
      `android/app/.cxx/` (167 archivos) y `analysis.txt`,
      `analysis_output.txt`; añadirlos al `.gitignore`.
- [ ] Decidir si `.claude/settings.local.json` (permisos personales) debe
      estar en el repositorio.
- [ ] Resolver los 2 `TODO` de `add_product_page.dart` (componetizar el
      formulario; unificar `GeneralTextformfield` → `FinalTextFormField`).
- [ ] Reemplazar la API obsoleta `Share.shareXFiles` por `SharePlus` en
      `check_page.dart` (se puede hacer dentro de ACT-01).
- [ ] Revisar los avisos informativos restantes de `flutter analyze`.
- [ ] Borrar las ramas ya fusionadas (`feature/multi-tienda`, `fix/login`,
      `feature/product-images`, `fix/cart`) en local y en GitHub.

---

## ⏸️ Pospuestas / bloqueadas

### ACT-05 · Publicación en Play Store
⏸️ Pospuesta el 2027-01-01 (faltan funcionalidades antes de publicar)

- [ ] `applicationId` definitivo (hoy `com.example.grocery_store`, que Play
      Store rechaza). **No se puede cambiar después de publicar.**
- [ ] Registrar de nuevo la app Android en Firebase con el nuevo id y
      reemplazar `google-services.json`.
- [ ] Keystore de release propio (guardarlo **fuera del repo**; sin él no se
      podrá actualizar la app) y configuración de firma.
- [ ] Nombre visible, icono (`flutter_launcher_icons` ya configurado) y versión.
- [ ] Generar App Bundle (`.aab`).
- [ ] Ficha de Play Store: descripción, capturas, política de privacidad.

### ACT-06 · Fotos de productos en Firebase Storage
⏸️ Bloqueada: requiere el plan **Blaze** (tarjeta). Decisión del 2026-12-20.

- Hoy: fotos de cámara/galería como miniaturas en Firestore (≤ 80 KB) y URLs
  de internet (PR #3).
- Cuando se active Blaze: subir las fotos a Storage a calidad completa y
  guardar la URL; migrar las miniaturas existentes. Solo cambia dónde se
  guardan (`ProductImagePicker`); la interfaz queda igual.

---

## ✅ Finalizadas

| # | Tarea | Fusionada | PR |
|---|---|---|---|
| F-01 | Cobro atómico con validación de stock real | 2026-11-19 | [#1](https://github.com/Josemndoza2718/Grocery_Store/pull/1) |
| F-02 | Sesión por usuario (sin datos del usuario anterior) y clientes en Firestore | 2026-11-19 | [#1](https://github.com/Josemndoza2718/Grocery_Store/pull/1) |
| F-03 | Build Android al día (Gradle 8.12, AGP 8.7.3, Kotlin 2.1.0, NDK 27) y cierres inesperados corregidos | 2026-11-19 | [#1](https://github.com/Josemndoza2718/Grocery_Store/pull/1) |
| F-04 | Rediseño **multi-tienda** completo, fases 0–5 ([plan](PLAN_MULTITIENDA.md)): tiendas, roles, datos por tienda, migración | 2026-11-19 | [#1](https://github.com/Josemndoza2718/Grocery_Store/pull/1) |
| F-05 | Empleados por código de invitación; archivar y restaurar tiendas | 2026-11-19 | [#1](https://github.com/Josemndoza2718/Grocery_Store/pull/1) |
| F-06 | Login: mensajes de error claros y sin política de contraseña al entrar | 2026-12-20 | [#2](https://github.com/Josemndoza2718/Grocery_Store/pull/2) |
| F-07 | Imágenes de productos visibles en todos los dispositivos (URL + miniaturas) | 2027-01-01 | [#3](https://github.com/Josemndoza2718/Grocery_Store/pull/3) |
| F-08 | Formulario de producto: no borra la imagen al editar, sin URL heredada, conserva código y fecha, muestra errores | 2027-01-01 | [#3](https://github.com/Josemndoza2718/Grocery_Store/pull/3) |
| F-09 | Carrito: paneles que no se cierran, cambios que no se pierden, sin carritos "fantasma" | 2027-01-01 | [#4](https://github.com/Josemndoza2718/Grocery_Store/pull/4) |

---

## Bitácora

Entradas más recientes primero.

- **2027-01-01** — Aclarado en ACT-01: el botón a trasladar es "Enviar
  factura" de la pestaña **Factura**; se añade corregir su título.
- **2027-01-01** — Se crea este diario. Se registran las nuevas tareas
  ACT-01 a ACT-04 (compartir carrito, tasas automáticas, interfaces por rol,
  analítica), la limpieza técnica ACT-07 y se pospone la publicación en Play
  Store (ACT-05).
- **2027-01-01** — Fusionado PR #4 (carrito) y PR #3 (imágenes de productos).
- **2026-12-20** — Fusionado PR #2 (login). Se decide posponer Firebase
  Storage hasta tener plan Blaze (ACT-06).
- **2026-11-19** — Fusionado PR #1: rediseño multi-tienda completo y
  correcciones de estabilidad.
