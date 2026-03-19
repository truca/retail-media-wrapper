# TODO: Home Popup

## Fase 1: Especificacion Funcional
- [x] Definir user stories y criterios de aceptacion
- [x] Clarificar logica de construccion de ads (un elemento por dia, horas)
- [x] Confirmar: solo Chile (token key FACL)
- [x] Confirmar: fire-and-forget (no bloquea creacion de campana)
- [x] Confirmar: imagenes deben ser de contentstack.io

## Fase 2: Diseno Tecnico
- [x] Analizar patron OsmosService para integracion HTTP
- [x] Analizar flujo de creacion de servicios en campaign-groups.service.ts
- [x] Analizar service type seeder, GraphQL inputs, y flags de habilitacion
- [x] Analizar frontend: ServiceType enum, SERVICES_MAP, serviceStepRegistry, form configs
- [x] Analizar filtros del Planner (SERVICE_TYPE_OPTIONS)

## Fase 3: Plan de Implementacion
- [x] Definir tareas, dependencias y criterios de verificacion

---

## Fase 4: Ejecutar

### Paso 1 -- Documentacion
- [x] Crear `docs/features/home-popup/FEATURE.md`
- [x] Crear `docs/features/home-popup/TODO.md`
  - Archivos: `docs/features/home-popup/FEATURE.md`, `docs/features/home-popup/TODO.md`
  - Depende de: nada
  - Verificacion: documentos creados y revisados

### Paso 2 -- Backend: Service Type en seeder
- [x] Agregar `{ typeCode: 'HOME_POPUP', typeName: 'Home Popup', description: 'Popup publicitario en homepage', hasBudgetField: false }` al seeder
  - Archivos: `retail-media-service/prisma/seeders/service-type.seeder.ts`
  - Depende de: nada
  - Verificacion: `npx prisma db seed` ejecuta sin errores, ServiceType HOME_POPUP existe en BD

### Paso 3 -- Backend: GraphQL Input Type
- [x] Crear `HomePopupFormInput` con campos: `serviceType`, `startDate`, `endDate`, `startHour` (default 9), `endHour` (default 9), `redirectLink`, `desktopImageLink`, `mobileImageLink`
- [x] Agregar `homePopupEnabled?: boolean` y `homePopupForm?: HomePopupFormInput` a `CreateCampaignGroupInput`
  - Archivos: `retail-media-service/src/graphql/inputs/home-popup-form.input.ts` (NUEVO), `retail-media-service/src/graphql/inputs/create-campaign-group.input.ts`
  - Depende de: nada
  - Verificacion: TypeScript compila, schema GraphQL incluye los nuevos campos

### Paso 4 -- Backend: VAS Popup Service (CRUD completo)
- [x] Crear `VasPopupService` (NestJS injectable, patron OsmosService):
  - `getToken()`: POST a auth URL con Basic Auth + CF Access headers, extrae key FACL
  - `createPopup(serviceId, ads)`: POST a VAS popup URL con Bearer token, incluye `id: serviceId`
  - `updatePopup(serviceId, ads)`: PUT a VAS popup URL `/{serviceId}` con Bearer token
  - `deletePopup(serviceId)`: DELETE a VAS popup URL `/{serviceId}` con Bearer token
  - `buildAdsPayload(form)`: Construye array de ads con logica de un elemento por dia
  - `implementPopup(serviceId, form)`: Orquesta getToken + buildAdsPayload + createPopup
- [x] Agregar variables de entorno a `.env.example` y `src/config/configuration.ts`:
  - `VAS_POPUP_AUTH_URL`, `VAS_POPUP_API_URL`, `VAS_POPUP_BASIC_AUTH`, `VAS_POPUP_CF_CLIENT_ID`, `VAS_POPUP_CF_CLIENT_SECRET`, `VAS_POPUP_TOKEN_KEY`
- [x] Registrar `VasPopupService` en `media-services.module.ts`
  - Archivos: `retail-media-service/src/media-services/services/vas-popup.service.ts` (NUEVO), `retail-media-service/src/config/configuration.ts`, `retail-media-service/.env.example`, `retail-media-service/src/media-services/media-services.module.ts`
  - Depende de: nada
  - Verificacion: servicio se instancia correctamente, TypeScript compila

### Paso 5 -- Backend: Tests unitarios de buildAdsPayload (100% coverage)
- [x] Crear tests para `buildAdsPayload` cubriendo todos los casos:
  - Campana de 1 dia (mismo dia inicio y fin)
  - Campana de 2 dias
  - Campana de 3+ dias (dias intermedios con hora 0-23)
  - Formato de fecha sin ceros de prefijo (enero=1, octubre=10)
  - Sufijo correcto en imagenes (?format=webp&width=600 / ?format=webp&width=450)
  - Horas correctas en primer dia, ultimo dia, dias intermedios
  - Edge case: startHour=0, endHour=23
  - Edge case: startHour=endHour en un solo dia
  - Campana larga (10+ dias)
  - Verificar redirect URL en cada elemento
  - Verificar que el ID del servicio se incluye en el payload
  - Archivos: `retail-media-service/src/media-services/services/__tests__/vas-popup.service.spec.ts` (NUEVO)
  - Depende de: Paso 4
  - Verificacion: `npm test -- --testPathPattern=vas-popup` pasa, coverage 100% en buildAdsPayload

### Paso 6 -- Backend: Integrar en flujo de creacion
- [x] En `campaign-groups.service.ts` STEP 4, agregar bloque para `homePopupEnabled`:
  ```typescript
  if (dto.homePopupEnabled && dto.homePopupForm) {
    const serviceInfo = await this.createServiceRecord(tx, campaignGroup.id, dto.homePopupForm, ...);
    createdServices.push(serviceInfo);
  }
  ```
- [x] Despues de la transaccion, ejecutar asincrono con transicion a IMPLEMENTED:
  ```typescript
  if (dto.homePopupEnabled && dto.homePopupForm) {
    this.vasPopupService.implementPopup(serviceId, dto.homePopupForm)
      .then(() => this.transitionServiceToImplemented(serviceId))
      .catch(err => this.logger.error(`Failed to implement Home Popup: ${err.message}`));
  }
  ```
- [x] Inyectar `VasPopupService` en el constructor de `CampaignGroupsService`
- [x] Crear mutation/endpoint `retryHomePopupImplementation(serviceId)`:
  - Lee los datos del servicio desde BD
  - Reintenta getToken + createPopup
  - Si exitoso: transiciona a IMPLEMENTED
  - Si falla: retorna error al frontend
  - Archivos: `retail-media-service/src/campaign-management/services/campaign-groups.service.ts`, resolver o controller correspondiente
  - Depende de: Paso 3, Paso 4
  - Verificacion: crear campana con homePopupEnabled=true crea servicio con typeCode HOME_POPUP y ejecuta llamadas VAS; reintento funciona para servicios no implementados

### Paso 7 -- Frontend: Service Type + metadata
- [x] Agregar `HOME_POPUP = 'homePopup'` al enum `ServiceType`
- [x] Agregar `homePopup: boolean` a `ServiceSelection` y `homePopup: false` a `DEFAULT_SERVICE_SELECTION`
- [x] Agregar metadata: `{ label: 'Home Popup', description: 'Popup en homepage', order: 9 }`
- [x] Agregar al `serviceMap` en `getEnabledServices()`
  - Archivos: `retail-media-ui/app/components/Wizard/types/services.ts`
  - Depende de: nada
  - Verificacion: TypeScript compila, Home Popup aparece en lista de servicios del Wizard

### Paso 8 -- Frontend: Form config + validacion + preview + alert
- [x] Crear form config con revelacion progresiva:
  - Grupo 1 (siempre visible): redirectLink, desktopImageLink, mobileImageLink, startDate, startHour
  - Grupo 2 (aparece al llenar inicio): endDate (default: startDate+1), endHour (default: startHour-1 con wrap)
- [x] Preview de imagenes: al ingresar URLs, mostrar `<img>` con sufijo aplicado (desktop ?format=webp&width=600, mobile ?format=webp&width=450)
- [x] Alert de cache: si startDate+startHour es menos de 1h en el futuro, mostrar alerta informativa
- [x] Selector hora fin: labels `01:00`-`24:00`, valores 0-23 (label = valor + 1)
- [x] Crear validacion Yup: campos requeridos, endDate >= startDate, URLs validas, imagenes comienzan con `https://images.contentstack.io`
  - Archivos: `retail-media-ui/app/components/Wizard/services/homePopup/config.ts` (NUEVO)
  - Depende de: Paso 7
  - Verificacion: formulario renderiza, preview funciona, alert aparece cuando corresponde

### Paso 9 -- Frontend: Transformer + registro
- [x] Crear transformer que mapea los datos del formulario al formato de la mutation GraphQL
- [x] Registrar en `SERVICES_MAP` de `services/index.ts`
- [x] Registrar step en `serviceStepRegistry.ts`
  - Archivos: `retail-media-ui/app/components/Wizard/services/homePopup/transformer.ts` (NUEVO), `retail-media-ui/app/components/Wizard/services/index.ts`, `retail-media-ui/app/components/Wizard/config/serviceStepRegistry.ts`
  - Depende de: Paso 8
  - Verificacion: seleccionar Home Popup en Wizard muestra el formulario completo

### Paso 10 -- Frontend: Mutation + filtro Planner + boton reintentar
- [x] Agregar `homePopupEnabled` y `homePopupForm` al input de `createCampaignGroup` mutation
- [x] Agregar `{ label: "Home Popup", value: "homePopupEnabled" }` a `SERVICE_TYPE_OPTIONS`
- [x] Agregar boton "Reintentar implementacion" en la card de la campana en el Planner cuando el servicio Home Popup NO esta en IMPLEMENTED
  - Al presionar: llama a mutation/endpoint que reintenta la llamada create al VAS
  - Archivos: `retail-media-ui/app/lib/graphql/campaign-groups/mutations.ts`, `retail-media-ui/app/components/Planner/constants.ts`, componente de card del Planner (a identificar)
  - Depende de: Paso 3 (GraphQL input debe existir), Paso 6 (endpoint de reintento)
  - Verificacion: mutation incluye campos Home Popup, filtro visible en Planner, boton aparece si servicio no esta IMPLEMENTED

### Paso 11 -- Backend E2E Test
- [x] Crear test E2E mockeando Prisma con `MockPrismaFactory`:
  - Crear campana con homePopupEnabled + homePopupForm -> servicio tipo HOME_POPUP creado
  - Mock de VAS HTTP calls (getToken + createPopup)
  - Verificar que se construye el payload de ads correctamente
  - Archivos: `retail-media-service/test/home-popup.e2e-spec.ts` (NUEVO)
  - Depende de: Paso 6
  - Verificacion: `npm run test:e2e -- --testPathPattern=home-popup` pasa

### Paso 12 -- Frontend E2E Test (Playwright)
- [x] Crear test Playwright:
  1. Navegar al Wizard de creacion de campana
  2. Seleccionar solo Home Popup como servicio
  3. Llenar formulario con datos validos
  4. Validar que la campana aparece correctamente en el Planner
  5. Validar que el filtro "Home Popup" funciona
  - Archivos: `retail-media-ui/e2e/home-popup.spec.ts` (NUEVO)
  - Depende de: Paso 10
  - Verificacion: `npx playwright test e2e/home-popup.spec.ts` pasa

### Paso 13 -- Script de test
- [x] Crear script que:
  1. Levanta PostgreSQL via docker-compose
  2. Ejecuta migraciones y seeds
  3. Inicia el backend (retail-media-service)
  4. Inicia el frontend (retail-media-ui)
  5. Ejecuta tests de Playwright
  - Archivos: `scripts/test-home-popup.sh` (NUEVO)
  - Depende de: Paso 11, Paso 12
  - Verificacion: `./scripts/test-home-popup.sh` ejecuta el flujo completo

---

## Dependencias

```
Paso 2 (seeder)         -> independiente
Paso 3 (GraphQL input)  -> independiente
Paso 4 (VAS service)    -> independiente
Paso 5 (unit tests)     -> Paso 4
Paso 6 (integracion)    -> Paso 3, Paso 4
Paso 7 (frontend enum)  -> independiente
Paso 8 (form config)    -> Paso 7
Paso 9 (transformer)    -> Paso 8
Paso 10 (mutation)      -> Paso 3, Paso 9
Paso 11 (backend E2E)   -> Paso 6
Paso 12 (frontend E2E)  -> Paso 10
Paso 13 (script)        -> Paso 11, Paso 12
```

## Resumen de archivos

| Archivo | Paso | Accion |
|---------|------|--------|
| `docs/features/home-popup/FEATURE.md` | 1 | NUEVO |
| `docs/features/home-popup/TODO.md` | 1 | NUEVO |
| `retail-media-service/prisma/seeders/service-type.seeder.ts` | 2 | Modificar |
| `retail-media-service/src/graphql/inputs/home-popup-form.input.ts` | 3 | NUEVO |
| `retail-media-service/src/graphql/inputs/create-campaign-group.input.ts` | 3 | Modificar |
| `retail-media-service/src/media-services/services/vas-popup.service.ts` | 4 | NUEVO |
| `retail-media-service/src/config/configuration.ts` | 4 | Modificar |
| `retail-media-service/.env.example` | 4 | Modificar |
| `retail-media-service/src/media-services/media-services.module.ts` | 4 | Modificar |
| `retail-media-service/src/media-services/services/__tests__/vas-popup.service.spec.ts` | 5 | NUEVO |
| `retail-media-service/src/campaign-management/services/campaign-groups.service.ts` | 6 | Modificar |
| `retail-media-ui/app/components/Wizard/types/services.ts` | 7 | Modificar |
| `retail-media-ui/app/components/Wizard/services/homePopup/config.ts` | 8 | NUEVO |
| `retail-media-ui/app/components/Wizard/services/homePopup/transformer.ts` | 9 | NUEVO |
| `retail-media-ui/app/components/Wizard/services/index.ts` | 9 | Modificar |
| `retail-media-ui/app/components/Wizard/config/serviceStepRegistry.ts` | 9 | Modificar |
| `retail-media-ui/app/lib/graphql/campaign-groups/mutations.ts` | 10 | Modificar |
| `retail-media-ui/app/components/Planner/constants.ts` | 10 | Modificar |
| `retail-media-service/test/home-popup.e2e-spec.ts` | 11 | NUEVO |
| `retail-media-ui/e2e/home-popup.spec.ts` | 12 | NUEVO |
| `scripts/test-home-popup.sh` | 13 | NUEVO |
