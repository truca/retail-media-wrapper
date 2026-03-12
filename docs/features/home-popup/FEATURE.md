# Feature: Home Popup

Nuevo tipo de servicio que permite crear popups publicitarios en la homepage de Falabella Chile. Al crear el servicio, el sistema ejecuta automaticamente llamadas HTTP al VAS (Value Added Services) de Falabella para implementar el popup sin intervencion manual.

---

## User Stories

1. **Como** planner, **quiero** crear un servicio de tipo "Home Popup" dentro de una campana, **para** mostrar un popup publicitario en la homepage de Falabella Chile durante un rango de fechas y horas especifico.

2. **Como** planner, **quiero** que al crear el servicio Home Popup se implementen automaticamente las llamadas al VAS de Falabella, **para** no tener que gestionar manualmente la activacion del popup.

3. **Como** planner, **quiero** filtrar campanas por tipo de servicio "Home Popup" en el Planner, **para** visualizar rapidamente las campanas que incluyen este servicio.

---

## Criterios de Aceptacion

### Formulario de creacion

El formulario tiene dos grupos de campos con revelacion progresiva:

**Grupo 1 - Visibles siempre**:

| Campo | Tipo | Requerido | Validacion |
|-------|------|-----------|------------|
| Link de redireccion | Input URL | SI | URL valida |
| Imagen desktop | Input URL | SI | Debe comenzar con `https://images.contentstack.io` |
| Imagen mobile | Input URL | SI | Debe comenzar con `https://images.contentstack.io` |
| Fecha inicio | Date picker | SI | Fecha valida |
| Hora inicio | Select (0-23) | SI | Entero 0-23, default 9 |

**Grupo 2 - Aparecen al seleccionar fecha y hora de inicio** (prellenados):

| Campo | Tipo | Requerido | Default (calculado) | Validacion |
|-------|------|-----------|---------------------|------------|
| Fecha fin | Date picker | SI | startDate + 1 dia | >= fecha inicio |
| Hora fin | Select (0-23) | SI | startHour - 1 (para completar 24h) | Entero 0-23 |

Ejemplo: si el usuario selecciona inicio 15/03 a las 9, aparece fin prellenado 16/03 a las 8 (24 horas exactas).

### Opciones de hora

**Hora inicio**: opciones `00:00` a `23:00`, valores 0 a 23. Default: 9 (muestra "09:00").

**Hora fin**: las labels van de `01:00` a `24:00`, pero los valores van de 0 a 23 (label = valor + 1). Default: calculado como `startHour - 1`. Asi el valor se envia directo al VAS como `hour.to` sin transformacion.

| Label | Valor |
|-------|-------|
| 01:00 | 0 |
| 02:00 | 1 |
| ... | ... |
| 09:00 | 8 |
| ... | ... |
| 24:00 | 23 |

### Logica de defaults de termino

Cuando el usuario selecciona fecha y hora de inicio:
- **Fecha fin** = fecha inicio + 1 dia
- **Hora fin** = startHour - 1 (wrap: si startHour es 0, hora fin = 23)
- Esto genera 24 horas exactas de cobertura por defecto
- El usuario puede modificar ambos valores libremente

### Alert de cache VAS (1 hora)

El VAS tiene un cache de 1 hora entre la llamada a la API y que se refleje en produccion. Si el usuario configura un popup que comienza en menos de 1 hora desde el momento actual, se muestra un **alert** en el formulario:

> "El popup puede tardar hasta 1 hora en reflejarse en produccion. Si el inicio es en menos de 1 hora, es posible que no se muestre a tiempo."

El alert es informativo, no bloquea la creacion.

### Integracion VAS - CRUD completo

El backend gestiona el ciclo de vida completo del popup via la API VAS:

**Create**: Al crear una campana con Home Popup, se ejecuta automaticamente:
1. Obtener token (POST auth con Basic Auth + CF Access headers)
2. Crear popup (POST con Bearer token, payload de ads + ID del servicio)
3. Si exitoso: transicionar el servicio a **IMPLEMENTED**
4. Si falla: loguear error, servicio queda en estado anterior

**Reintentar**: Si el servicio no logro implementarse (no esta en IMPLEMENTED), se muestra un boton "Reintentar implementacion" en la card de la campana en el Planner. Al presionarlo, se reintenta la llamada create al VAS con los mismos datos.

**Update**: Al editar el servicio Home Popup, se actualiza el popup en VAS (PUT con el mismo ID).

**Delete**: Al cancelar el servicio, se elimina el popup en VAS (DELETE por ID).

**ID del popup**: Se usa el ID del servicio en base de datos como identificador del popup en VAS. Esto permite vincular el popup VAS con el servicio para operaciones futuras.

### Construccion del payload de ads

El sistema genera **un elemento por dia** en el array `ads`, con la siguiente logica de horas:

| Caso | hour.from | hour.to |
|------|-----------|---------|
| Un solo dia (inicio = fin) | startHour | endHour |
| Primer dia (multi-dia) | startHour | 23 |
| Dias intermedios | 0 | 23 |
| Ultimo dia | 0 | endHour |

Cada elemento del array tiene un `id` (compartido en todos los elementos) mas los datos del dia:

```json
{
  "id": "{service_id}",
  "date": "YYYY/M/D",
  "hour": { "from": 9, "to": 23 },
  "redirect": "https://...",
  "images": {
    "desktop": "https://images.contentstack.io/...?format=webp&width=600",
    "mobile": "https://images.contentstack.io/...?format=webp&width=450"
  }
}
```

**Reglas**:
- El formato de fecha es `YYYY/M/D` (sin ceros de prefijo: enero=1, no 01)
- A las imagenes desktop se les agrega el sufijo `?format=webp&width=600`
- A las imagenes mobile se les agrega el sufijo `?format=webp&width=450`
- `hour.to` usa `endHour` directo (el selector de hora fin ya tiene el valor correcto gracias al desplazamiento de labels)

### Ejemplo completo

Campana del 15 al 17 de marzo 2026, hora inicio 9, hora fin 9:

```json
{
  "id": "clxyz123-service-id",
  "ads": [
    {
      "date": "2026/3/15",
      "hour": { "from": 9, "to": 23 },
      "redirect": "https://falabella.com/promo",
      "images": {
        "desktop": "https://images.contentstack.io/banner.jpg?format=webp&width=600",
        "mobile": "https://images.contentstack.io/banner.jpg?format=webp&width=450"
      }
    },
    {
      "date": "2026/3/16",
      "hour": { "from": 0, "to": 23 },
      "redirect": "https://falabella.com/promo",
      "images": {
        "desktop": "https://images.contentstack.io/banner.jpg?format=webp&width=600",
        "mobile": "https://images.contentstack.io/banner.jpg?format=webp&width=450"
      }
    },
    {
      "date": "2026/3/17",
      "hour": { "from": 0, "to": 8 },
      "redirect": "https://falabella.com/promo",
      "images": {
        "desktop": "https://images.contentstack.io/banner.jpg?format=webp&width=600",
        "mobile": "https://images.contentstack.io/banner.jpg?format=webp&width=450"
      }
    }
  ]
}
```

### Preview de imagenes

Al ingresar las URLs de imagen desktop y mobile, el formulario muestra un preview en tiempo real de como se veran las imagenes con el sufijo aplicado:

- **Desktop**: renderiza `<img>` con `src="{url}?format=webp&width=600"` y ancho maximo ~600px
- **Mobile**: renderiza `<img>` con `src="{url}?format=webp&width=450"` y ancho maximo ~450px

El preview permite al usuario validar que las imagenes se ven correctamente antes de crear el popup. Si la URL no es valida o no carga, se muestra un placeholder con mensaje de error.

### Filtro en Planner

Se agrega la opcion "Home Popup" al filtro de tipos de servicio en el Planner, permitiendo filtrar campanas que contengan este servicio.

---

## Flujo de Usuario

### Creacion de campana con Home Popup

1. Usuario abre el Wizard de creacion de campana
2. En el paso de seleccion de servicios, activa "Home Popup"
3. Se habilita el tab de Home Popup en el paso de detalles de servicio
4. Usuario llena links (redireccion, imagenes desktop/mobile)
5. Al cargar las URLs de imagenes, se muestra un **preview** de como se veran con el sufijo aplicado (desktop: `?format=webp&width=600`, mobile: `?format=webp&width=450`)
6. Usuario selecciona fecha y hora de inicio → aparecen fecha/hora de fin prellenados
7. Si el popup comienza en menos de 1 hora, se muestra alert informativo sobre cache VAS
8. Usuario completa el resto de la campana y presiona "Submit"
9. Backend crea la campana y el servicio Home Popup en base de datos
10. Backend ejecuta automaticamente:
    - Obtiene token del VAS
    - Construye el payload de ads (un elemento por dia, con ID del servicio)
    - POST al VAS para crear el popup
11. Si exitoso: servicio transiciona a **IMPLEMENTED**
12. Si falla: se loguea error, servicio queda en estado anterior
13. Usuario ve la campana creada en el Planner

### Visualizacion en Planner

1. Usuario navega al Planner
2. En los filtros, selecciona "Home Popup" en tipo de servicio
3. El Planner muestra solo campanas que contengan un servicio Home Popup

---

## Alcance

- **Incluido**: Nuevo tipo de servicio HOME_POPUP, formulario con revelacion progresiva y preview de imagenes, CRUD completo via VAS (create con ID, update, delete), transicion automatica a IMPLEMENTED, alert de cache 1h, filtro en Planner, tests unitarios y E2E
- **Excluido**: Soporte para paises distintos a Chile, metricas del popup

---

## Decisiones Tecnicas

### Llamada VAS asincrona con transicion

La llamada HTTP al VAS se ejecuta de forma asincrona. Si es exitosa, se transiciona el servicio a IMPLEMENTED. Si falla, se loguea el error y el servicio queda en su estado anterior, permitiendo reintentos manuales o gestion del error.

### CRUD completo con ID

Se usa el ID del servicio en BD como identificador del popup en VAS. Esto permite vincular popup ↔ servicio para update y delete. El ID se envia en el payload del create y se usa en la URL para update/delete.

### Un elemento por dia en ads

El VAS requiere un objeto por dia, no un rango. Esto permite control granular de horas por dia (primer dia desde hora inicio, ultimo dia hasta hora fin, intermedios 0-23).

### Validacion de URLs de imagenes

Las imagenes deben provenir de `https://images.contentstack.io` para garantizar que son assets gestionados por el CMS de Falabella. El backend agrega automaticamente los parametros de formato y tamano.

### Patron OsmosService

La integracion HTTP sigue el patron de `OsmosService` existente: servicio injectable NestJS, ConfigService para credenciales, manejo de errores con logging.

### Solo Chile

El token del VAS usa la key `FACL` (Falabella Chile). No se soportan otros paises en esta version.
