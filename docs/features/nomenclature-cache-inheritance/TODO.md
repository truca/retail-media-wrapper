# TODO: Herencia de Cache de Nomenclaturas MediaOn entre Campanas

## Fase 1: Especificacion Funcional
- [x] Definir user stories y criterios de aceptacion
- [x] Documentar flujo de usuario (clone y edit)
- [x] Confirmar prioridad de resolucion: nomenclature > cache > recalcular
- [x] Confirmar acumulacion de cache entre generaciones
- [x] Confirmar que cache value preserva prefijo original (no se recompone)

## Fase 2: Diseno Tecnico
- [x] Analizar codigo existente (GraphQL types, queries, inputs, frontend flow)
- [x] Disenar cambios en GraphQL schema (type + input)
- [x] Disenar cambios en frontend (query, transform, mutation)
- [x] Disenar cambios en backend (path de creacion)
- [x] Documentar archivos a modificar

## Fase 3: Plan de Implementacion
- [x] Definir tareas con dependencias y verificacion

---

## Fase 4: Ejecutar

### Paso 1 -- Backend: Exponer cache en GraphQL type y mapper
- [x] Agregar campo `strategyNomenclatureCache` (GraphQLJSON, nullable) a `CampaignGroupType`
- [x] Agregar mapeo `strategyNomenclatureCache: campaign.strategyNomenclatureCache ?? undefined` en `CampaignGroupMapper.toGraphQL`
  - Archivos:
    - `retail-media-service/src/graphql/types/campaign-group.type.ts`
    - `retail-media-service/src/graphql/mappers/campaign-group.mapper.ts`
  - Depende de: nada
  - Verificacion: query `getCampaignGroup` de una campana existente con cache retorna el campo con datos

### Paso 2 -- Backend: Aceptar cache en GraphQL input y resolver
- [x] Agregar campo `strategyNomenclatureCache` (GraphQLJSON, nullable) a `CampaignGroupInputType`
- [x] Agregar `strategyNomenclatureCache` a `CreateCampaignGroupInput` interface en service
- [x] Pasar `strategyNomenclatureCache: data.strategyNomenclatureCache` al `createDto` en el resolver
  - Archivos:
    - `retail-media-service/src/graphql/inputs/create-campaign-group.input.ts`
    - `retail-media-service/src/graphql/resolvers/campaign-groups.resolver.ts`
    - `retail-media-service/src/campaign-management/services/campaign-groups.service.ts` (interface)
  - Depende de: nada
  - Verificacion: TypeScript compila, mutation acepta campo sin error

### Paso 3 -- Backend: Usar cache heredado en path de creacion
- [x] En Step 7: merge `dto.strategyNomenclatureCache` (heredado) con cache de BD
- [x] Persistir cache heredado incluso sin nuevos entries (`hasInheritedCache`)
- [x] Nota: `resolveStrategyNomenclature` (update path) no necesita cambios — lee cache de BD directamente
  - Archivos:
    - `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: Paso 2
  - Verificacion: crear campana con cache heredado → estrategias sin nomenclature pero con labels matchean en cache heredado → usan nomenclatura cacheada

### Paso 4 -- Frontend: Agregar campo a query y clone transform
- [x] Agregar `strategyNomenclatureCache` a `GET_CAMPAIGN_GROUP`
- [x] En `transformCampaignToWizardData`: preservar `campaign.strategyNomenclatureCache` en wizardData
  - Archivos:
    - `retail-media-ui/app/lib/graphql/campaign-groups/queries.ts`
    - `retail-media-ui/app/campaign-groups/[campaignId]/clone/transformCloneData.ts`
  - Depende de: Paso 1
  - Verificacion: al abrir pagina de clone, wizardData contiene `strategyNomenclatureCache` con datos

### Paso 5 -- Frontend: Enviar cache en mutation
- [x] En `transformWizardDataToMutationInput`: incluir `strategyNomenclatureCache` en el input
  - Archivos:
    - `retail-media-ui/app/components/Wizard/utils/transformToMutationInput.ts`
  - Depende de: Paso 2, Paso 4
  - Verificacion: network request del create incluye `strategyNomenclatureCache` en el payload

### Paso 6 -- Verificacion E2E
- [ ] Crear campana A con 3 estrategias MediaOn → verificar cache poblado
- [ ] Clonar A en B, quitar una estrategia → verificar cache heredado integro
- [ ] Clonar B en C, re-agregar la estrategia quitada → verificar cache hit (nomenclatura original preservada)
- [ ] En C, agregar estrategia nueva → verificar cache miss, calculo nuevo, cache actualizado
  - Depende de: Paso 3, Paso 5
  - Verificacion: todas las nomenclaturas coinciden con las esperadas

---

## Dependencias

```
Paso 1 (type/mapper)  →  Paso 4 (frontend query necesita campo expuesto)
Paso 2 (input/resolver) →  Paso 3 (service necesita campo en DTO)
                         →  Paso 5 (frontend necesita campo aceptado)
Paso 3 + Paso 5        →  Paso 6 (verificacion E2E)
```

### Resumen de archivos modificados

| Archivo | Paso |
|---|---|
| `retail-media-service/src/graphql/types/campaign-group.type.ts` | 1 |
| `retail-media-service/src/graphql/mappers/campaign-group.mapper.ts` | 1 |
| `retail-media-service/src/graphql/inputs/create-campaign-group.input.ts` | 2 |
| `retail-media-service/src/graphql/resolvers/campaign-groups.resolver.ts` | 2 |
| `retail-media-service/src/campaign-management/services/campaign-groups.service.ts` | 2, 3 |
| `retail-media-ui/app/lib/graphql/campaign-groups/queries.ts` | 4 |
| `retail-media-ui/app/campaign-groups/[campaignId]/clone/transformCloneData.ts` | 4 |
| `retail-media-ui/app/components/Wizard/utils/transformToMutationInput.ts` | 5 |
