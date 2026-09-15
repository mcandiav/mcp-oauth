---
name: 10-speckit-motor-artefactos
description: Arquitectura Speckit motor-artefactos para todos los proyectos del workspace @Acer
---

# Speckit: motor compartido + artefactos por proyecto

## Principio

Speckit se usa con arquitectura **motor → artefactos**:

| Capa | Ubicación | Responsabilidad |
|------|-----------|-----------------|
| **Motor** | `motor-speckit/` en la raíz de `@Acer` | Skills, templates, scripts, constitution compartidos |
| **Artefactos** | `<Proyecto>/specs/NNN-nombre-feature/` | `spec.md`, `plan.md`, `tasks.md` del producto |

## Obligatorio para agentes

1. **No instalar** Speckit completo dentro de cada proyecto.
2. Al trabajar un feature con Speckit:
   - Leer motor desde `@Acer/motor-speckit/` (skills + `.specify/templates`).
   - Escribir artefactos solo en el **repo del producto** activo (`specs/`).
3. El `README.md` del producto es la fuente de verdad de arquitectura de ese producto; Speckit **ordena** el trabajo, no la reemplaza.
4. En conflicto entre Speckit y README del producto → gana el **README del producto** (rol Arquitecto).
5. Documentar en bitácora del producto cuando se cree un Speckit `NNN` nuevo.

## Prohibido

- Crear un segundo motor Speckit por proyecto “por costumbre”.
- Guardar specs de un producto dentro de `motor-speckit/`.
- Mezclar specs de varios productos en una sola carpeta central de artefactos.

## Referencias

- Motor: `@Acer/motor-speckit/README.md`
- Índice workspace: `@Acer/README.md` (sección Speckit)
- Ejemplo artefactos: `FAQ-Delivery/specs/003-admin-consola-tenant/`