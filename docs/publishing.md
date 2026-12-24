# Publicar en itch.io

## Generar el ZIP

`tools/package_itch.sh` exporta el juego y crea `build/netcreatures-itch.zip`. Sin Godot instalado: en GitHub, **Actions → Export Web → Run workflow**, y descargar el artefacto `netcreatures-itch` (al descomprimirlo sale el ZIP que se sube).

## Crear la página (solo la primera vez)

En itch.io, con tu cuenta: **Dashboard → Create new project**.

| Campo | Valor |
|---|---|
| Title | NetCreatures |
| Kind of project | **HTML** |
| Pricing | **No payments** |
| Uploads | `netcreatures-itch.zip`, y marcar **This file will be played in the browser** |
| Embed options | Tamaño **1280 × 720**, con **Fullscreen button** |
| SharedArrayBuffer support | **Desactivado** (no hace falta) |
| Visibility | **Draft** para probarlo tú. Para los alumnos, **Restricted** con contraseña, o **Public** cuando esté listo |

## Texto para la página

> Captura criaturas conectándolas a tu red y combate con protocolos reales. NetCreatures es un juego de rol gratuito para practicar lo que se ve en Redes Locales (1º de SMR): direcciones IP, capas, cables y diagnóstico de averías.
>
> **Controles:** flechas o WASD para moverse, Espacio para hablar y usar cosas, ratón para los menús.
>
> **Tu partida** se guarda sola en este navegador. En tu casa, usa Guardar / Exportar para llevártela a otro ordenador.
>
> Versión de prueba: Región 1 y primer gimnasio. Gráficos del proyecto Tuxemon (CC BY-SA 4.0); autores en la pantalla Créditos.

## Actualizar

Subir el ZIP nuevo en **Edit game**, marcarlo como jugable en el navegador y quitar el anterior. Conviene avisar a los alumnos de que exporten la partida antes: itch.io puede cambiar la dirección interna del juego y, con ella, el guardado del navegador.
