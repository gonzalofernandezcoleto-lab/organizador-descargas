# 🗂️ Organizador de Descargas

Script de PowerShell que ordena tu carpeta de **Descargas** (o cualquier otra) moviendo cada archivo a una subcarpeta según su tipo. Funciona en Windows sin instalar nada.

```
Descargas/
├── Imágenes/      .jpg .png .webp .heic ...
├── Vídeos/        .mp4 .mov .mkv ...
├── Música/        .mp3 .wav .flac ...
├── Documentos/    .pdf .docx .xlsx .txt ...
├── Comprimidos/   .zip .rar .7z ...
├── Programas/     .exe .msi ...
├── Código/        .html .js .py .json ...
└── Otros/
```

## Qué lo hace seguro

- **Modo simulación** (`-Simular`): enseña qué haría sin tocar nada.
- **Nunca sobrescribe**: si ya existe un archivo con ese nombre, lo guarda como `foto (1).jpg`.
- **No toca descargas a medias** (`.crdownload`, `.part`, `.tmp`) ni archivos modificados en los últimos 10 minutos.
- **Se puede deshacer** (`-Deshacer`): guarda un registro de cada movimiento y devuelve todo a su sitio.

## Uso

```powershell
# Ver qué haría, sin mover nada
.\organizar.ps1 -Simular

# Ordenar Descargas
.\organizar.ps1

# Ordenar otra carpeta, separando también por mes (Imágenes\2026-12\...)
.\organizar.ps1 -Carpeta "D:\Fotos sueltas" -PorMes

# Deshacer lo último
.\organizar.ps1 -Deshacer

# Que se ordene solo cada día a las 21:00 (tarea programada de Windows)
.\organizar.ps1 -Programar -Hora 21:00
```

Para quitar la tarea programada:

```powershell
Unregister-ScheduledTask -TaskName 'Organizador de Descargas'
```

> Si Windows no deja ejecutar scripts, ábrelo así:
> `powershell -ExecutionPolicy Bypass -File .\organizar.ps1 -Simular`

## Personalizar

Las categorías están al principio de `organizar.ps1`, en `$tipos`. Añade o quita extensiones como quieras.

## Licencia

MIT
