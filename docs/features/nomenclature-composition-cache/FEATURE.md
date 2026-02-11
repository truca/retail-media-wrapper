# Feature: Composicion de Nomenclaturas y Cache de Estrategias MediaOn

Extiende la feature de [Service & Strategy Nomenclature](../service-strategy-nomenclature/FEATURE.md) para componer las nomenclaturas finales de servicios y estrategias con la nomenclatura de la campana como prefijo, e implementa un cache por campana para estabilizar nomenclaturas de estrategias MediaOn.

Actualmente las nomenclaturas de servicios y estrategias se calculan en el frontend. Este cambio **mueve el calculo completo al backend**: el backend genera la nomenclatura base de cada servicio/estrategia y la compone con la nomenclatura de campana como prefijo.

---

## User Stories

1. **Como** planner, **quiero** que la nomenclatura de cada servicio y estrategia incluya la nomenclatura de campana como prefijo, **para** tener identificadores completos que vinculen el servicio con su campana en reportes y seguimiento.

2. **Como** planner, **quiero** que las nomenclaturas de estrategias MediaOn se fijen al momento de creacion y se reutilicen siempre, **para** que si el mapeo cambia o la campana se clona, las estrategias conserven su nomenclatura original.

3. **Como** planner, **quiero** que al clonar una campana la nomenclatura se actualice con el mes actual, **para** que la campana clonada refleje su periodo real.

---

## Criterios de Aceptacion

### Composicion de Nomenclaturas

**Todos** los servicios y estrategias reciben la nomenclatura de campana como prefijo:

```
{nomenclatura_campana}-{nomenclatura_base}
```

Ejemplo no-MediaOn: `FACL-LAB-TC-A0100-CAMP01-SAMSUNG_2025-02-SA-Patrocinado-Trafico-Abierto`
Ejemplo MediaOn: `FACL-LAB-TC-A0100-CAMP01-SAMSUNG_2025-02-FB-Facebook-Trafico-Mix`

### Nomenclaturas son inmutables (read-only)

Una vez creada, la nomenclatura de un servicio o estrategia **no se modifica**. En los formularios de edicion se muestra como campo **no editable**. Esto significa que al editar una campana, nunca se recalculan nomenclaturas de servicios o estrategias existentes. Solo se componen nomenclaturas para servicios/estrategias **nuevos** que se agreguen durante la edicion.

### Diferencia entre no-MediaOn y MediaOn

| Aspecto | no-MediaOn | MediaOn |
|---|---|---|
| Prefijo campana | SI | SI |
| Se recompone al clonar | SI (usa nueva nomenclatura de campana) | NO (conserva nomenclatura original del cache) |
| Se modifica al editar | NO (inmutable una vez creada) | NO (inmutable, ademas cacheada) |

### Cache de Nomenclaturas MediaOn

Las estrategias MediaOn se reutilizan frecuentemente. Para garantizar estabilidad, la nomenclatura **completa** (prefijo + base) se cachea al momento de creacion:

- **Columna**: `strategyNomenclatureCache Json?` en `CampaignGroup`
- **Key**: labels del cascade unidas por `|` (ej: `Facebook & Instagram|Trafico al sitio web|Facebook & Instagram - Trafico|Remarketing & Lookalike|CPC`)
- **Value**: nomenclatura completa incluyendo prefijo (ej: `FACL-LAB-TC-A0100-CAMP01-SAMSUNG_2025-02-FB-Facebook-Trafico-Mix`)
- **Flujo**:
  1. Al crear/actualizar una estrategia MediaOn, construir la cache key desde los labels
  2. Si `strategyNomenclatureCache[key]` existe -> usar el valor cacheado completo
  3. Si no existe -> componer `nomenclatura_campana_actual-nomenclatura_base` y guardarla en el cache
- **Persistencia**: las entries del cache **nunca se borran**, ni siquiera si se quita la estrategia. Si se vuelve a agregar la misma estrategia, recupera la nomenclatura original.

### Ejemplo completo del ciclo de vida

```
1. Creo campana (nomenclatura: campanaA_2025-02) con MediaOn estrategia A (base: FB-Facebook-Trafico-Mix)
   -> Nomenclatura final: campanaA_2025-02-FB-Facebook-Trafico-Mix
   -> Cache: {"Facebook & Instagram|...|CPC": "campanaA_2025-02-FB-Facebook-Trafico-Mix"}

2. Clono la campana en Marzo
   -> Campana clonada: campanaA_2025-03
   -> Cache se copia integro del original
   -> Estrategia A clonada: campanaA_2025-02-FB-Facebook-Trafico-Mix (del cache, NO cambia)
   -> Servicios no-MediaOn: se recomponen con campanaA_2025-03-...

3. En Marzo, quito estrategia A de la campana clonada
   -> Cache sigue teniendo la entry (no se borra)

4. En Marzo, agrego estrategia B (base: GG-Search-Trafico-Brand_Cat)
   -> Nomenclatura: campanaA_2025-03-GG-Search-Trafico-Brand_Cat (usa nomenclatura campana ACTUAL)
   -> Cache: {"FB key": "campanaA_2025-02-FB-...", "GG key": "campanaA_2025-03-GG-Search-..."}

5. En Abril, vuelvo a agregar estrategia A
   -> Cache hit! -> campanaA_2025-02-FB-Facebook-Trafico-Mix (la original)
```

### Clonacion

Al clonar una campana:
- La nomenclatura de campana se copia, pero se reemplaza el sufijo `_YYYY-MM` con el mes actual
- Las nomenclaturas de servicios **no-MediaOn** se recomponen con la nueva nomenclatura de campana
- El `strategyNomenclatureCache` se copia integro del source
- Las nomenclaturas de estrategias **MediaOn** se toman del cache copiado (preservan el prefijo original)

---

## Flujo de Usuario

### Creacion de campana
1. Usuario crea campana en el Wizard, selecciona servicios y configura estrategias MediaOn.
2. Presiona "Submit".
3. Frontend envia los **labels** de cada estrategia MediaOn (medio, objetivo, formato, segmentacion, tipo compra). **No calcula nomenclaturas** — eso lo hace el backend.
4. Backend genera nomenclatura de campana.
5. Backend calcula nomenclatura base de cada servicio (por `typeCode` desde `SERVICE_NOMENCLATURE`) y cada estrategia (por labels desde `STRATEGY_NOMENCLATURE`).
6. Backend compone nomenclaturas finales: `nomenclatura_campana-nomenclatura_base` para todos.
7. Para MediaOn: verifica cache -> si key existe usa el cacheado, si no compone y guarda en cache.
8. Para no-MediaOn: siempre compone con nomenclatura de campana actual.
9. Backend persiste todo en BD.

### Edicion de campana
1. Las nomenclaturas existentes son **inmutables** — se muestran como campos read-only, no se recalculan.
2. Si se agrega un **nuevo** servicio no-MediaOn, se compone con la nomenclatura de campana actual.
3. Si se agrega una **nueva** estrategia MediaOn, se verifica cache primero. Si no existe, se compone con nomenclatura actual y se guarda en cache.

### Clonacion
1. Se copia la nomenclatura de campana, reemplazando `_YYYY-MM` con el mes de la fecha actual.
2. Se copia el `strategyNomenclatureCache` integro del source.
3. Se recomponen las nomenclaturas de servicios no-MediaOn con el nuevo prefijo.
4. Las estrategias MediaOn clonadas usan los valores del cache copiado.

---

## Calculo completo en Backend

El backend es la unica fuente de verdad para nomenclaturas. Calcula la nomenclatura base de cada servicio y estrategia usando los mapas `SERVICE_NOMENCLATURE` (por `typeCode`) y `STRATEGY_NOMENCLATURE` (por labels), y luego compone la nomenclatura final con el prefijo de campana.

El frontend **no calcula ni envia nomenclaturas**. Solo envia los labels de cada estrategia MediaOn (necesarios para el lookup y la cache key).

### Por que en el backend?
1. La nomenclatura de campana se genera DESPUES de crear el campaign group (necesita categorias, brands, etc. resueltos). El frontend no tiene acceso a este valor al momento del submit.
2. Centralizar el calculo en el backend evita inconsistencias entre frontend y backend, y permite actualizar los mapas de nomenclatura en un solo lugar.

---

## Alcance

- **Incluido**: Mover calculo de nomenclaturas de servicios y estrategias al backend, composicion con prefijo de campana, cache de MediaOn con nomenclatura completa, reemplazo de mes en clonacion, recomposicion de servicios no-MediaOn clonados, passthrough de labels al backend, eliminar calculo de nomenclaturas del frontend.
- **Excluido**: Migracion retroactiva de campanas existentes, edicion manual de nomenclaturas, limpieza de entries del cache.

---

## Decisiones Tecnicas

### Mapas de nomenclatura en backend

Se replican los mapas `SERVICE_NOMENCLATURE` (5 entries, por `typeCode`) y `STRATEGY_NOMENCLATURE` (16 entries, por labels) del frontend al backend (`nomenclature.util.ts`). El backend es la unica fuente de verdad para el calculo de nomenclaturas. El frontend deja de calcularlas.

### Labels de MediaOn al backend

Para construir la cache key y buscar la nomenclatura en `STRATEGY_NOMENCLATURE`, el backend necesita los labels del cascade (no los IDs). Se agregan 5 campos opcionales al `MediaOnStrategyInput` de GraphQL: `mediumLabel`, `objectiveLabel`, `formatsLabel`, `segmentationLabel`, `purchaseTypeLabel`. El frontend ya los tiene almacenados (Paso 4 de la feature anterior).

### Cache key

La cache key usa el mismo formato que el lookup de nomenclaturas: labels unidas por `|`. Esto permite una correspondencia directa entre el calculo y el cache.

### Cache value = nomenclatura completa

El cache almacena la nomenclatura **completa** (con prefijo de campana), no solo la base. Esto permite que al clonar o re-agregar una estrategia, se use exactamente la misma nomenclatura que tenia originalmente, preservando el mes y prefijo de campana del momento en que se creo.

### Formato de fecha en nomenclatura de campana

La nomenclatura de campana termina con `_YYYY-MM`, tomado del `startDate` de la campana. Al clonar, se reemplaza este sufijo con el mes actual usando regex `_\d{4}-\d{2}$`.
