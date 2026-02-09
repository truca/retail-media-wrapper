# Feature: Service & Strategy Nomenclature

Actualmente la plataforma genera nomenclaturas solo a nivel de campaña (CampaignGroup). Esta feature extiende la generación de nomenclaturas a **servicios** (Sponsored Product, Sponsored Brand, Banners, etc.) y **estrategias MediaOn** (Facebook, Google Ads, TikTok, etc.), permitiendo identificadores estandarizados en cada nivel de la jerarquía campaña → servicio → estrategia.

Las nomenclaturas se calculan en el **frontend** al momento de crear/editar una campaña (pre-submit) y se persisten en el backend. Son **read-only** en los formularios de edición.

---

## User Stories

1. **Como** planner, **quiero** que al crear una campaña se genere automáticamente una nomenclatura para cada servicio y cada estrategia MediaOn, **para** tener identificadores estandarizados que faciliten el seguimiento y reporting.

2. **Como** planner, **quiero** ver las nomenclaturas de servicios y estrategias en los formularios de edición (read-only), **para** poder referenciarlas sin riesgo de modificarlas accidentalmente.

---

## Criterios de Aceptación

### Nomenclatura de Servicios

Al crear una campaña, cada servicio no-MediaOn recibe nomenclatura fija por `typeCode`:

| ServiceType | Nomenclatura |
|---|---|
| `SPONSORED_PRODUCT` | `SA-Patrocinado-Trafico-Abierto` |
| `SPONSORED_BRAND` | `SB-Patrocinado-Trafico-Abierto` |
| `BANNER_FADS` | `AM-Banners-Trafico-Prospecting` |
| `BANNER_GENERIC` | `AM-Video-Trafico-Prospecting` |
| `BANNER_MENU` | `APP-Trafico-Prospecting` |
| `MEDIA_ON`, `RATING_REVIEW`, `GENERAL` | Sin nomenclatura de servicio |

### Nomenclatura de Estrategias MediaOn

Cada estrategia recibe nomenclatura basada en la combinación de cascade (Medio + Objetivo + Formato/Estrategia + Segmentación + Tipo de Compra):

| Medio | Objetivo | Estrategia (=Format) | Segmentación | Tipo Compra | Nomenclatura |
|---|---|---|---|---|---|
| Facebook & Instagram | Tráfico al sitio web | Facebook & Instagram - Tráfico | Remarketing & Lookalike | CPC | `FB-Facebook-Trafico-Mix` |
| Facebook & Instagram | Alcance | Facebook & Instagram - Alcance | Prospecting | CPM | `FB-Facebook-Alcance-Intereses` |
| Facebook & Instagram | Alcance | Facebook & Instagram - RNF | Prospecting | CPM | `FB-Facebook-R&F-Intereses` |
| Facebook & Instagram | Conversión | Facebook & Instagram - Conversión | Advantage (RMKT, Lookalike e intereses) | CPC | `FB-Facebook-Conversion-Advantage` |
| Google Ads | Tráfico al sitio web | Google Search | Keywords | CPC | `GG-Search-Trafico-Brand_Cat` |
| Google Ads | Alcance | Google Youtube | Mix Audience | CPV | `GG-Youtube-Alcance-Mix` |
| Google Ads | Conversión | Google Demand Gen | Mix Audience | CPC | `GG-Demand-Conversion-Mix` |
| Google Ads | Conversión | Google Performance Max | Feed de productos | CPC | `GG-Pmax-Conversion-Smart` |
| Google Ads | Conversión | Google Shopping | Feed de productos | CPC | `GG-Shopping-Trafico-Generico` |
| Google Ads | Tráfico al sitio web | Google Display | Mix Audience | CPC | `GG-Display-Trafico-Mix` |
| Tik Tok | Tráfico al sitio web | Tik Tok Tráfico | Mix Audience | CPC | `TT-Tiktok-Trafico-Mix` |
| Tik Tok | Alcance | Tik Tok Alcance | Mix Audience | CPM | `TT-Tiktok-Alcance-Abierto` |
| Tik Tok | Conversion | Tik Tok Conversion | Mix Audience | CPC | `TT-TikTok-Conversion-Mix` |
| Tik Tok | Tráfico al sitio web | Tik Tok Pangle | Mix Audience | CPC | `TT-Tiktok-Trafico-Pangle` |
| Tik Tok | Alcance | Tik Tok Reach (R&F) | Mix Audience | CPC | `TT-Tiktok-Reach-Mix` |
| RTB House | Conversion | RTB Conversion | Mix Audience | CPC | `RH-Banner-Conversion-Dinamico` |
| RTB House | Alcance | RTB Alcance | Mix Audience | CPM | `RH-Banner-Alcance-Dinamico` |
| Spotify | Alcance | Spotify Alcance | Mix Audience | CPM | `SY-Display-Alcance-Abierto` |

**Excluidas**: DPA y DABA (obsoletas, migradas a conversión/advantage).

### Reglas Generales

- Si una combinación de cascade no tiene match en el mapeo → la función retorna `null` (función pura, sin side-effects). El logging se hace en el call site.
- En edición, si se agregan nuevos servicios/estrategias, se les calcula nomenclatura. Los existentes no se tocan.
- Las nomenclaturas se muestran **read-only** en los formularios de edición.
- Cálculo ocurre en el **frontend** antes del submit. El backend solo persiste.
- Son **independientes** de la nomenclatura de campaña.
- Solo aplica a campañas nuevas (no retroactivo).
- Las funciones de cálculo reciben `(campaign, service)` y `(campaign, service, strategy)` como parámetros — future-proof para usar datos de la campaña en el cálculo.
- Las funciones de cálculo son **puras**: sin side-effects, sin I/O, determinísticas. Reciben datos, retornan `string | null`.
- Todos los casos del CSV deben estar cubiertos por tests unitarios con título descriptivo: `"caso -> resultado"` (ej: `"SPONSORED_PRODUCT -> SA-Patrocinado-Trafico-Abierto"`, `"Facebook & Instagram + Tráfico + ... -> FB-Facebook-Trafico-Mix"`).

---

## Flujo de Usuario

1. Usuario crea campaña en el Wizard, selecciona servicios y configura estrategias MediaOn.
2. Presiona "Submit".
3. **Pre-submit (invisible):** UI calcula nomenclaturas para servicios y estrategias.
4. Mutation enviada al backend con nomenclaturas incluidas.
5. Backend persiste en `Service.nomenclature` y `ServiceStrategy.nomenclature`.
6. En modo edición: nomenclaturas visibles como campos read-only en los formularios.

---

## Alcance

- **Incluido**: Generación de nomenclatura para servicios no-MediaOn y estrategias MediaOn, persistencia en backend, display read-only en edición, cálculo en nuevas creaciones y nuevos servicios/estrategias en edición.
- **Excluido**: Migración retroactiva de datos existentes, edición manual de nomenclaturas, nomenclatura para RATING_REVIEW/GENERAL/CAMPAIGN_GROUP, administración del mapeo desde la UI, almacenamiento del mapeo en BD.

---

## Decisiones Técnicas

### "Estrategia" del CSV = "Format" del cascade

La columna **Estrategia** del CSV corresponde al campo **`formatsId`** en el cascade de la UI. Sin este campo, combinaciones como "Facebook & Instagram + Alcance + Prospecting + CPM" no serían diferenciables (rows 3 y 4 del CSV).

Lookup key: `mediumId` + `objectiveId` + `formatsId` + `segmentationId` + `purchaseTypeId`.

### Labels del cascade

La UI almacena IDs de cascade, pero el mapeo usa nombres. Solución: almacenar labels junto a IDs en el form data del cascade para resolver sin queries adicionales.

### Split Backend/Frontend

- **Backend** (mínimo): migración + schema + pass-through de nomenclature.
- **Frontend** (grueso): utilidad de nomenclatura, labels, cálculo pre-submit, display read-only.

`Service.nomenclature` ya existe en Prisma schema y GraphQL input — 0 cambios backend para servicios.
`ServiceStrategy.nomenclature` no existe — requiere migración + GraphQL input/output.
