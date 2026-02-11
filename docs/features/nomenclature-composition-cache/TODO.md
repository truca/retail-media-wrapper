# TODO: Composicion de Nomenclaturas y Cache de Estrategias MediaOn

## Fase 1: Especificacion Funcional
- [x] Definir user stories y criterios de aceptacion
- [x] Clarificar reglas de composicion (prefijo campana para TODOS, diferencia en persistencia)
- [x] Confirmar: MediaOn SI lleva prefijo, pero se cachea completo y no cambia
- [x] Confirmar: nomenclaturas son inmutables (read-only) una vez creadas, no se recalculan al editar
- [x] Confirmar: cache guarda nomenclatura completa (prefijo + base), entries nunca se borran
- [x] Confirmar: clonacion reemplaza mes en campana, recompone no-MediaOn, copia cache MediaOn

## Fase 2: Diseno Tecnico
- [x] Analizar codigo existente (nomenclature.util.ts, campaign-groups.service.ts, clone-helpers.ts)
- [x] Analizar flujo de creacion: nomenclatura de campana se genera ~linea 566 del service
- [x] Analizar flujo de update: updateOrCreateService y updateOrCreateMediaOnService
- [x] Analizar flujo de clonacion: extractBaseCampaignData copia nomenclatura as-is (sin reemplazo de mes)
- [x] Identificar que labels ya se almacenan en frontend (Paso 4 feature anterior) pero no se envian al backend
- [x] Disenar cache key = labels unidas por `|`, cache value = nomenclatura COMPLETA con prefijo
- [x] Documentar cambios necesarios por archivo

## Fase 3: Plan de Implementacion
- [x] Definir tareas, dependencias y criterios de verificacion

---

## Fase 4: Ejecutar

### Paso 7 -- Backend: Migracion + nueva columna
- [x] Agregar `strategyNomenclatureCache Json? @map("strategy_nomenclature_cache")` a `CampaignGroup` en `prisma/schema.prisma`
- [x] Correr `npx prisma migrate dev`
  - Archivos: `retail-media-service/prisma/schema.prisma`, `prisma/migrations/20260211172037_add_strategy_nomenclature_cache`
  - Depende de: nada
  - Verificacion: columna existe en la BD, TypeScript compila

### Paso 8 -- Backend: Utilidades de nomenclatura (calculo completo)
- [x] Agregar `SERVICE_NOMENCLATURE` map a `nomenclature.util.ts` (replica del frontend, 5 entries por typeCode)
- [x] Agregar `STRATEGY_NOMENCLATURE` map a `nomenclature.util.ts` (replica del frontend, 16 entries por labels)
- [x] Agregar `getServiceNomenclatureByTypeCode(typeCode) -> string | null`
- [x] Agregar `getStrategyNomenclatureByLabels(medium, objective, formats, segmentation, purchaseType) -> string | null` (une labels por `|` y busca en mapa)
- [x] Agregar `composeNomenclatureWithPrefix(campaignNom, baseNom) -> string` (retorna `campaignNom-baseNom`)
- [x] Agregar `buildStrategyCacheKey(5 labels) -> string` (labels unidas por `|`)
- [x] Agregar `replaceNomenclatureMonth(nomenclature, newDate?) -> string` (reemplaza `_YYYY-MM` al final)
- [x] Tests unitarios para cada funcion (21 tests pasan)
  - Archivos: `retail-media-service/src/campaign-management/utils/nomenclature.util.ts`, `retail-media-service/src/campaign-management/utils/nomenclature.util.spec.ts`
  - Depende de: nada
  - Verificacion: tests pasan

### Paso 9 -- Backend: Labels en GraphQL input + passthrough
- [x] Agregar 5 campos opcionales a `MediaOnStrategyInput`: `mediumLabel`, `objectiveLabel`, `formatsLabel`, `segmentationLabel`, `purchaseTypeLabel`
- [x] Pasar labels en `transformMediaOnForm` del resolver
- [x] Agregar labels a interfaces `MediaOnStrategy`, `CreateCampaignGroupInput.mediaOnForm.strategies`, `createMediaOnServiceRecord` parameter
- [x] TypeScript compila sin errores
  - Archivos:
    - `retail-media-service/src/graphql/inputs/media-on-form.input.ts`
    - `retail-media-service/src/graphql/resolvers/campaign-groups.resolver.ts`
    - `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: nada
  - Verificacion: labels llegan al service layer

### Paso 10 -- Backend: Calculo y composicion de nomenclaturas (path de creacion)
- [x] Despues de generar nomenclatura de campana, recorrer los servicios creados
- [x] Para cada servicio no-MediaOn: calcular nomenclatura base con `getServiceNomenclatureByTypeCode(typeCode)`, componer con prefijo de campana, y actualizar `Service.nomenclature`
- [x] Para MediaOn: calcular nomenclatura base con `getStrategyNomenclatureByLabels(labels)` — manejado junto con cache (Paso 12)
- [x] Nota: el backend calcula la nomenclatura base, NO usa la del frontend
  - Archivos: `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: Paso 8
  - Verificacion: crear campana con Sponsored Product -> nomenclatura del servicio = `nomenclatura_campana-SA-Patrocinado-Trafico-Abierto`

### Paso 11 -- Backend: Composicion de nomenclaturas (path de update)
- [x] En `updateOrCreateService`, componer nomenclatura con prefijo de campana solo para servicios **nuevos** (no-MediaOn)
- [x] Leer la nomenclatura de campana del campaign group existente
- [x] Nota: servicios existentes conservan su nomenclatura intacta (inmutable)
  - Archivos: `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: Paso 8
  - Verificacion: agregar nuevo servicio en edicion -> nomenclatura compuesta con prefijo; servicio existente -> nomenclatura no cambia

### Paso 12 -- Backend: Cache de nomenclaturas MediaOn (path de creacion)
- [x] En el path de creacion (despues de generar nomenclatura), implementar logica de cache:
  1. Leer `strategyNomenclatureCache` del campaign group
  2. Para cada strategy: construir cache key desde labels con `buildStrategyCacheKey`
  3. Si key existe en cache -> usar nomenclatura cacheada completa
  4. Si key no existe -> calcular nomenclatura base con `getStrategyNomenclatureByLabels(labels)`, componer con prefijo de campana, y guardarla en cache
  5. Si el cache cambio -> persistir `strategyNomenclatureCache` con update al campaign group
- [x] Nota: la nomenclatura cacheada incluye el prefijo de campana del momento de creacion
- [x] Nota: el backend calcula la nomenclatura base desde `STRATEGY_NOMENCLATURE`, NO usa la del frontend
  - Archivos: `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: Paso 7, Paso 8, Paso 9
  - Verificacion: crear estrategia MediaOn -> cache poblado con nomenclatura completa

### Paso 13 -- Backend: Cache de nomenclaturas MediaOn (path de update)
- [x] En `updateOrCreateMediaOnService`, aplicar logica de cache via helper `resolveStrategyNomenclature`
- [x] Leer `strategyNomenclatureCache` del campaign group, verificar cache, componer si no existe, persistir si cambio
- [x] Nota: la logica de cache aplica para todas las estrategias (existentes recuperan del cache, nuevas se calculan y cachean)
  - Archivos: `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: Paso 12
  - Verificacion: agregar nueva estrategia MediaOn en edicion -> cache consultado y actualizado

### Paso 14 -- Backend: Clonacion -- reemplazar mes y recomponer
- [x] En `extractBaseCampaignData`: reemplazar `_YYYY-MM` en nomenclatura con mes actual usando `replaceNomenclatureMonth`
- [x] En `extractBaseCampaignData`: copiar `strategyNomenclatureCache` del source (as-is, con nomenclaturas completas)
- [x] En `cloneCampaign`, despues del loop de servicios: recorrer servicios no-MediaOn y actualizar nomenclaturas con `nueva_nomenclatura_campana-nomenclatura_base`
- [x] Las estrategias MediaOn clonadas ya tienen su nomenclatura del cache (no se tocan)
  - Archivos:
    - `retail-media-service/src/campaign-management/clone-helpers.ts`
    - `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
    - `retail-media-service/src/campaign-management/interfaces/campaign-cloning.interface.ts`
  - Depende de: Paso 8
  - Verificacion: clonar campana -> nomenclatura campana tiene mes actual, servicios no-MediaOn recompuestos, MediaOn conservan nomenclatura original del cache

### Paso 15 -- Frontend: Enviar labels y dejar de calcular nomenclaturas
- [x] En `transformMediaOnData`, agregar `mediumLabel`, `objectiveLabel`, `formatsLabel`, `segmentationLabel`, `purchaseTypeLabel` al output de cada strategy
- [x] Dejar de enviar `nomenclature` calculada en frontend para strategies (el backend la calcula)
  - Archivos: `retail-media-ui/app/components/Wizard/services/mediaOn/transformer.ts`
  - Depende de: Paso 9
  - Verificacion: network request incluye labels en strategies de MediaOn, nomenclaturas ya no se envian desde frontend

### Paso 16 -- Documentacion
- [x] Actualizar `FEATURE.md` con resultados finales
- [x] Marcar todos los pasos como completados en `TODO.md`

---

## Dependencias

```
Paso 7 (migracion)     ->  Paso 12, 13 (cache usa la nueva columna)
Paso 8 (utilidades)    ->  Paso 10, 11, 12, 13, 14 (todos usan las funciones)
Paso 9 (labels input)  ->  Paso 12, 13 (cache necesita labels), Paso 15 (frontend envia labels)
Paso 10 (create)       ->  Paso 11 (update, misma logica)
Paso 12 (cache create) ->  Paso 13 (cache update, misma logica)
```

### Resumen de archivos modificados

| Archivo | Pasos |
|---|---|
| `retail-media-service/prisma/schema.prisma` | 7 |
| `retail-media-service/src/campaign-management/utils/nomenclature.util.ts` | 8 |
| `retail-media-service/src/campaign-management/utils/nomenclature.util.spec.ts` | 8 |
| `retail-media-service/src/graphql/inputs/media-on-form.input.ts` | 9 |
| `retail-media-service/src/graphql/resolvers/campaign-groups.resolver.ts` | 9 |
| `retail-media-service/src/graphql/mappers/campaign-group.mapper.spec.ts` | 7 (fix mock) |
| `retail-media-service/src/campaign-management/services/campaign-groups.service.ts` | 9, 10, 11, 12, 13, 14 |
| `retail-media-service/src/campaign-management/clone-helpers.ts` | 14 |
| `retail-media-service/src/campaign-management/interfaces/campaign-cloning.interface.ts` | 14 |
| `retail-media-ui/app/components/Wizard/services/mediaOn/transformer.ts` | 15 |
