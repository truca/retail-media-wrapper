# Feature: Herencia de Cache de Nomenclaturas MediaOn entre Campanas

Extiende la feature de [Nomenclature Composition Cache](../nomenclature-composition-cache/FEATURE.md) para que el `strategyNomenclatureCache` sea portable entre campanas a traves del frontend. Actualmente el cache solo existe internamente en el backend y no se transporta en los flujos de clone/edit, lo que causa que estrategias re-agregadas se recalculen en vez de reutilizar su nomenclatura original.

---

## Problema

Escenario:
1. Campana A tiene 3 estrategias MediaOn con nomenclaturas cacheadas
2. Clono A en B, quitando la estrategia 2
3. Clono B en C, re-agregando la estrategia 2

En el paso 3, la estrategia 2 es "nueva" para C (no tiene `nomenclature` propio). El cache de A tenia la entry, pero el cache de B tambien la tiene (las entries nunca se borran). Sin embargo, el cache de B **no viaja al frontend** y por lo tanto no llega al `create` de C. El backend recalcula la nomenclatura desde cero con el prefijo de la nueva campana, perdiendo la nomenclatura original.

Lo mismo aplica en edit: si elimino una estrategia y luego la re-agrego, el backend ya tiene el cache en BD (funciona). Pero si el flujo pasa por el frontend (como en clone), el cache se pierde.

---

## User Stories

1. **Como** planner, **quiero** que al clonar una campana, el cache de nomenclaturas de estrategias MediaOn se herede en la nueva campana, **para** que si re-agrego una estrategia que existio antes, recupere su nomenclatura original sin recalcularla.

2. **Como** planner, **quiero** que al editar una campana y agregar una estrategia que fue eliminada previamente, la nomenclatura se recupere del cache, **para** mantener consistencia con la nomenclatura original.

---

## Criterios de Aceptacion

1. `getCampaignGroup` expone `strategyNomenclatureCache` en la respuesta GraphQL
2. El frontend recibe y transporta el cache en los flujos de clone y edit
3. La mutacion `createCampaignGroup` acepta `strategyNomenclatureCache` como input opcional (JSON)
4. Al crear una campana (clone), si se pasa un cache heredado, se usa como cache inicial
5. Prioridad de resolucion de nomenclatura para estrategias MediaOn:
   - (1) `strategy.nomenclature` existente (preservar tal cual)
   - (2) Cache heredado por labels (buscar por cache key)
   - (3) Recalcular desde cero (componer con prefijo de campana actual)
6. El cache se acumula entre generaciones: campana A (5 entries) + campana B agrega 1 nueva → campana C hereda las 6

---

## Flujo de Usuario

### Clonacion
1. Planner abre la pagina de clone
2. Frontend fetcha campana source via `getCampaignGroup`, que ahora incluye `strategyNomenclatureCache`
3. `transformCloneData` preserva el cache en los datos iniciales del wizard
4. Planner modifica estrategias (agrega/quita) y hace submit
5. Frontend envia el cache heredado en la mutacion `createCampaignGroup`
6. Backend usa el cache como base inicial:
   - Estrategias con `nomenclature` propio: se preservan tal cual
   - Estrategias sin `nomenclature` pero con labels que matchean en el cache: se usa la nomenclatura cacheada
   - Estrategias completamente nuevas: se calcula y se agrega al cache
7. Backend persiste el cache actualizado en la nueva campana

### Edicion
1. Backend ya tiene el cache en BD (no necesita viajar por frontend)
2. Al agregar una estrategia eliminada previamente, el cache tiene la entry → se reutiliza
3. Funciona igual que antes (sin cambios necesarios en este flujo)

---

## Ejemplo completo del ciclo de vida

```
1. Creo campana A con 3 estrategias:
   - FB/Trafico → FACL-..._2025-02-FB-Facebook-Trafico-Mix
   - TT/Conversion → FACL-..._2025-02-TT-TikTok-Conversion-Mix
   - RTB/Conversion → FACL-..._2025-02-RH-Banner-Conversion-Dinamico
   Cache A: {fb_key: "...-FB-...", tt_key: "...-TT-...", rtb_key: "...-RH-..."}

2. Clono A en B, quitando TT/Conversion:
   - Cache B = Cache A (heredado integro, 3 entries)
   - FB/Trafico: preservada (strategy.nomenclature)
   - RTB/Conversion: preservada (strategy.nomenclature)

3. Clono B en C, re-agregando TT/Conversion:
   - Cache C = Cache B (heredado integro, 3 entries)
   - FB/Trafico: preservada (strategy.nomenclature)
   - RTB/Conversion: preservada (strategy.nomenclature)
   - TT/Conversion: SIN nomenclature propio, pero cache hit! → usa "...-TT-TikTok-Conversion-Mix"

4. En C, agrego nueva estrategia GG/Youtube/Alcance:
   - Cache miss → calcula: FACL-..._2025-04-GG-Youtube-Alcance-Mix
   - Cache C: {fb_key, tt_key, rtb_key, gg_key} (4 entries)
```

---

## Alcance

- **Incluido**:
  - Exponer `strategyNomenclatureCache` en GraphQL type de CampaignGroup
  - Agregar `strategyNomenclatureCache` al input de `createCampaignGroup`
  - Transportar el cache en el frontend (query → clone transform → mutation)
  - Usar cache heredado como base en el path de creacion del backend

- **Excluido**:
  - Migracion retroactiva de campanas existentes
  - UI para visualizar o editar el cache manualmente
  - Cambios en el path de edit (ya funciona via BD)
  - Limpieza de entries del cache

---

## Diseno Tecnico

### Analisis del codigo existente

**Estado actual del cache:**
- Columna `strategyNomenclatureCache Json?` ya existe en Prisma schema (`CampaignGroup`)
- Backend lo lee/escribe en `campaign-groups.service.ts` (Step 7 linea 670, update path linea 1788)
- `clone-helpers.ts:169` lo copia durante clonacion backend-side
- **NO** esta expuesto en GraphQL type (`campaign-group.type.ts`)
- **NO** esta aceptado en GraphQL input (`create-campaign-group.input.ts`)
- **NO** esta presente en ningun archivo del frontend

**Flujo de clone actual (via frontend):**
1. `useCampaignById` → query `GET_CAMPAIGN_GROUP` (no incluye cache)
2. `transformCampaignToWizardData` → mapea datos al wizard (no conoce cache)
3. `transformWizardDataToMutationInput` → arma el DTO para mutation (no incluye cache)
4. `getCreateCampaignGroupMutation` → ejecuta mutation `createCampaignGroup` (no envia cache)
5. Resolver arma `createDto` y llama `service.create()` (cache no llega)
6. Service lee cache de BD via `updatedResult.strategyNomenclatureCache` → esta vacio para campanas nuevas

### Cambios por capa

#### 1. Backend GraphQL Type (output)

**Archivo**: `retail-media-service/src/graphql/types/campaign-group.type.ts`

Agregar campo `strategyNomenclatureCache` como `GraphQLJSON` nullable. Este campo ya existe en el Prisma model, solo falta exponerlo en el type de GraphQL.

#### 2. Backend GraphQL Mapper

**Archivo**: `retail-media-service/src/graphql/mappers/campaign-group.mapper.ts`

Agregar mapeo `strategyNomenclatureCache: campaign.strategyNomenclatureCache ?? undefined` en el metodo `toGraphQL`.

#### 3. Backend GraphQL Input (create)

**Archivo**: `retail-media-service/src/graphql/inputs/create-campaign-group.input.ts`

Agregar campo opcional `strategyNomenclatureCache` como `GraphQLJSON` nullable al `CampaignGroupInputType`.

#### 4. Backend Resolver

**Archivo**: `retail-media-service/src/graphql/resolvers/campaign-groups.resolver.ts`

Pasar `strategyNomenclatureCache` del input al `createDto` (~linea 1130).

#### 5. Backend Service (path de creacion)

**Archivo**: `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`

En Step 7 (~linea 670), en vez de leer solo `updatedResult.strategyNomenclatureCache`, hacer merge con el cache heredado del DTO:
```
const inheritedCache = (dto.strategyNomenclatureCache as Record<string, string>) || {};
const dbCache = (updatedResult.strategyNomenclatureCache as Record<string, string>) || {};
const strategyCache = { ...inheritedCache, ...dbCache };
```

Tambien en `resolveStrategyNomenclature` (~linea 1788), incluir el cache heredado del DTO como base.

#### 6. Frontend Query

**Archivo**: `retail-media-ui/app/lib/graphql/campaign-groups/queries.ts`

Agregar `strategyNomenclatureCache` a la query `GET_CAMPAIGN_GROUP` (a nivel de campaign group, no de services).

#### 7. Frontend Clone Transform

**Archivo**: `retail-media-ui/app/campaign-groups/[campaignId]/clone/transformCloneData.ts`

Preservar `strategyNomenclatureCache` del campaign en el wizardData:
```
wizardData.strategyNomenclatureCache = campaign.strategyNomenclatureCache || undefined;
```

#### 8. Frontend Mutation Transform

**Archivo**: `retail-media-ui/app/components/Wizard/utils/transformToMutationInput.ts`

Pasar `strategyNomenclatureCache` del wizardData al input de la mutation:
```
...(wizardData.strategyNomenclatureCache && { strategyNomenclatureCache: wizardData.strategyNomenclatureCache }),
```

### Modelo de datos

No requiere cambios en Prisma schema. La columna `strategyNomenclatureCache` ya existe.

### APIs

No requiere resolvers custom. Solo se extiende el type/input existente.
