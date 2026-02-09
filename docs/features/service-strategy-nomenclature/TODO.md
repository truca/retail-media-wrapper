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

### Paso 1 — Backend: Migración + Schema
- [ ] Agregar `nomenclature String?` a `ServiceStrategy` en `prisma/schema.prisma`
- [ ] Correr `npx prisma migrate dev` para generar migración Postgres
  - Archivos: `retail-media-service/prisma/schema.prisma`, nueva migración en `prisma/migrations/`
  - Depende de: nada
  - Verificación: migración exitosa, campo visible en `prisma studio`

### Paso 2 — Backend: GraphQL input/output + persistencia
- [ ] Agregar `@Field(() => String, { nullable: true }) nomenclature` a `MediaOnStrategyInput`
- [ ] Agregar `@Field(() => String, { nullable: true }) nomenclature` a `ServiceStrategyType`
- [ ] Persistir `strategy.nomenclature` en `createMediaOnServiceRecord` (línea ~906)
- [ ] Persistir `strategy.nomenclature` en `updateOrCreateMediaOnService` (línea ~1570)
  - Archivos:
    - `retail-media-service/src/graphql/inputs/media-on-form.input.ts`
    - `retail-media-service/src/graphql/types/service-strategy.type.ts`
    - `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`
  - Depende de: Paso 1
  - Verificación: mutation de crear/editar campaña acepta y devuelve `nomenclature` en strategies

### Paso 3 — Frontend: Utilidad de nomenclatura
- [ ] Crear `app/lib/utils/nomenclature.ts` con:
  - `SERVICE_NOMENCLATURE` — mapa typeCode → nomenclatura
  - `STRATEGY_NOMENCLATURE` — mapa "medio|objetivo|formato|segmentacion|tipoCompra" → nomenclatura
  - `getServiceNomenclature(campaign, service): string | null` — **función pura**
  - `getStrategyNomenclature(campaign, service, strategy): string | null` — **función pura**
- [ ] Crear tests unitarios cubriendo **todos** los casos del CSV con título descriptivo:
  - Servicios (5 casos): `"SPONSORED_PRODUCT -> SA-Patrocinado-Trafico-Abierto"`, etc.
  - Estrategias (18 casos): `"Facebook & Instagram + Tráfico al sitio web + ... -> FB-Facebook-Trafico-Mix"`, etc.
  - Sin match: `"Combinación sin mapeo -> null"`, `"ServiceType sin nomenclatura (MEDIA_ON) -> null"`
  - Archivos: `retail-media-ui/app/lib/utils/nomenclature.ts` (nuevo), `retail-media-ui/app/lib/utils/__tests__/nomenclature.test.ts` (nuevo)
  - Depende de: nada
  - Verificación: todos los tests pasan, cada caso del CSV tiene su test

### Paso 4 — Frontend: Almacenar labels del cascade
- [ ] Agregar campos `mediumLabel`, `objectiveLabel`, `formatsLabel`, `segmentationLabel`, `purchaseTypeLabel` a `MediaOnStrategyFormData`
- [ ] En `StrategyForm.tsx`, almacenar label en cada `handleXxxChange` al seleccionar opción
  - Archivos:
    - `retail-media-ui/app/components/Wizard/services/mediaOn/types.ts`
    - `retail-media-ui/app/components/Wizard/services/mediaOn/components/StrategyForm.tsx`
  - Depende de: nada
  - Verificación: al seleccionar opciones del cascade, los labels se almacenan en el form state junto a los IDs

### Paso 5 — Frontend: Cálculo pre-submit + envío en mutation
- [ ] En el submit del Wizard (`CampaignWizard.tsx`), calcular nomenclaturas para todos los servicios y estrategias antes de llamar a la mutation
- [ ] Incluir `nomenclature` en `transformMediaOnData` (transformer)
- [ ] Incluir `nomenclature` en los campos devueltos de la mutation dinámica
  - Archivos:
    - `retail-media-ui/app/components/campaign-forms/CampaignWizard.tsx`
    - `retail-media-ui/app/components/Wizard/services/mediaOn/transformer.ts`
    - `retail-media-ui/app/lib/graphql/campaign-groups/mutations.ts`
  - Depende de: Paso 3, Paso 4
  - Verificación: al crear una campaña, el request GraphQL incluye `nomenclature` en cada servicio y estrategia

### Paso 6 — Frontend: Read-only en edición
- [ ] Incluir `nomenclature` en `EditDataContext.tsx` al unwrap de strategies del backend
- [ ] Mostrar nomenclature como campo read-only en `StrategyForm.tsx` (modo edición)
- [ ] Mostrar nomenclature de servicio como campo read-only en formularios de servicio (modo edición)
  - Archivos:
    - `retail-media-ui/app/contexts/EditDataContext.tsx`
    - `retail-media-ui/app/components/Wizard/services/mediaOn/components/StrategyForm.tsx`
  - Depende de: Paso 2, Paso 5
  - Verificación: al editar una campaña existente, nomenclaturas se muestran en los formularios sin posibilidad de edición
