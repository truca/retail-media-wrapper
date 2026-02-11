# TODO: Service & Strategy Nomenclature

## Fase 1: Especificación Funcional
- [x] Definir user stories y criterios de aceptación
- [x] Clarificar reglas de nomenclatura (fija por type, lookup por cascade)
- [x] Confirmar: cálculo en frontend, read-only en edición, independiente de campaña
- [x] Confirmar: sin migración retroactiva, solo campañas nuevas
- [x] Confirmar: funciones reciben (campaign, service/strategy) para future-proofing
- [x] Confirmar: combinaciones obsoletas (DPA, DABA) excluidas, "Revisar" incluidas
- [x] Confirmar: sin match → null (función pura, logging en call site)
- [x] Confirmar: funciones puras, todos los casos del CSV cubiertos en tests con título "caso -> resultado"

## Fase 2: Diseño Técnico
- [x] Analizar código existente (backend: schema, service layer, GraphQL inputs/outputs)
- [x] Analizar código existente (frontend: Wizard submit, strategy form, cascade, edit context)
- [x] Identificar que "Estrategia" del CSV = "Format" (formatsId) del cascade
- [x] Diseñar utilidad de nomenclatura (mapas + funciones con firma future-proof)
- [x] Definir split backend (mínimo) / frontend (grueso del trabajo)
- [x] Documentar cambios necesarios por archivo

## Fase 3: Plan de Implementación
- [x] Definir tareas, dependencias y criterios de verificación

## Fase 4: Ejecutar

### Paso 1 — Backend: Migración + Schema ✅
- [x] Agregar `nomenclature String?` a `ServiceStrategy` en `prisma/schema.prisma`
- [x] Correr `npx prisma migrate dev` → `20260209182438_add_nomenclature_to_service_strategy`
  - Archivos: `retail-media-service/prisma/schema.prisma`, `prisma/migrations/20260209182438_add_nomenclature_to_service_strategy/`

### Paso 2 — Backend: GraphQL input/output + persistencia ✅
- [x] Agregar `@Field nomenclature` a `MediaOnStrategyInput`
- [x] Agregar `@Field nomenclature` a `ServiceStrategyType`
- [x] Agregar `nomenclature` a `MediaOnStrategy` interface y firma de `createMediaOnServiceRecord`
- [x] Agregar `nomenclature` a `CreateCampaignGroupInput.mediaOnForm.strategies`
- [x] Persistir `strategy.nomenclature` en `createMediaOnServiceRecord`
- [x] Persistir `strategy.nomenclature` en `updateOrCreateMediaOnService` (2 puntos: existente y nuevo)
- [x] Pasar `strategy.nomenclature` en `transformMediaOnForm` del resolver
- [x] TypeScript compila sin errores

### Paso 3 — Frontend: Utilidad de nomenclatura ✅
- [x] Crear `app/lib/utils/nomenclature.ts` — funciones puras, mapas exportados
- [x] Crear `app/lib/utils/__tests__/nomenclature.test.ts` — 33 tests, todos pasan
  - 5 servicios mapeados + 6 casos null (typeCode sin mapeo, undefined, unknown)
  - 18 estrategias del CSV + 4 edge cases (sin mapeo, labels parciales, vacío)

### Paso 4 — Frontend: Almacenar labels del cascade ✅
- [x] Agregar campos `mediumLabel`, `objectiveLabel`, `formatsLabel`, `segmentationLabel`, `purchaseTypeLabel` a `MediaOnStrategyFormData`
- [x] En `StrategyForm.tsx`, almacenar label en cada `handleXxxChange` al seleccionar opción
  - Archivos:
    - `retail-media-ui/app/components/Wizard/services/mediaOn/types.ts`
    - `retail-media-ui/app/components/Wizard/services/mediaOn/components/StrategyForm.tsx`
  - Depende de: nada
  - Verificación: al seleccionar opciones del cascade, los labels se almacenan en el form state junto a los IDs

### Paso 5 — Frontend: Cálculo pre-submit + envío en mutation ✅
- [x] En el submit del Wizard (`CampaignWizard.tsx`), calcular nomenclaturas para estrategias MediaOn antes de llamar a la mutation
- [x] Incluir `nomenclature` en `transformMediaOnData` (transformer) — pass-through en forward y reverse
- [x] Incluir `nomenclature` en los campos devueltos de la mutation dinámica (`strategies { id nomenclature }`)
- [x] TypeScript compila sin errores
  - Archivos:
    - `retail-media-ui/app/components/campaign-forms/CampaignWizard.tsx`
    - `retail-media-ui/app/components/Wizard/services/mediaOn/transformer.ts`
    - `retail-media-ui/app/lib/graphql/campaign-groups/mutations.ts`
  - Depende de: Paso 3, Paso 4
  - Verificación: al crear una campaña, el request GraphQL incluye `nomenclature` en cada estrategia MediaOn
  - Nota: nomenclatura de servicio para tipos no-MediaOn requiere agregar `nomenclature` a sus GraphQL input types (backend)

### Paso 6 — Frontend: Read-only en edición ✅
- [x] Agregar `nomenclature` a las queries de strategies en `queries.ts` (GET_CAMPAIGN_GROUP, GET_SERVICE, GET_SERVICES_BY_CAMPAIGN_GROUP)
- [x] Incluir `nomenclature` en `EditDataContext.tsx` al unwrap de strategies del backend
- [x] Mostrar nomenclature como campo read-only en `StrategyForm.tsx` (modo edición)
- [x] TypeScript compila sin errores, 33 tests pasan
  - Archivos:
    - `retail-media-ui/app/lib/graphql/campaign-groups/queries.ts`
    - `retail-media-ui/app/contexts/EditDataContext.tsx`
    - `retail-media-ui/app/components/Wizard/services/mediaOn/components/StrategyForm.tsx`
  - Depende de: Paso 2, Paso 5
  - Verificación: al editar una campaña existente, nomenclaturas de estrategias se muestran como campo read-only en el formulario
