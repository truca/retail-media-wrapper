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
