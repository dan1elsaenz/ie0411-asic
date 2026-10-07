# Administración

Tareas reservadas al administrador del repositorio. Requieren `gh` autenticado
con una cuenta con permisos de administrador.

## Tokens de registro de runners

Cada integrante necesita un token para registrar su runner. El token es válido
durante una hora.

```bash
gh api -X POST repos/dan1elsaenz/ie0411-proyecto/actions/runners/registration-token --jq .token
```

## Estado de los runners

```bash
gh api repos/dan1elsaenz/ie0411-proyecto/actions/runners \
    --jq '.runners[] | [.name, .status, ([.labels[].name] | join(","))] | @tsv'
```

También se puede consultar en _Settings > Actions > Runners_.

GitHub elimina automáticamente un runner que pasa más de 14 días sin
conectarse. En ese caso, el integrante debe registrarlo de nuevo con un token
nuevo.

## Eliminar un runner

```bash
gh api repos/dan1elsaenz/ie0411-proyecto/actions/runners --jq '.runners[] | [.id, .name] | @tsv'
gh api -X DELETE repos/dan1elsaenz/ie0411-proyecto/actions/runners/<ID>
```

## Almacenamiento de artifacts

Los artifacts se conservan 14 días y consumen la cuota de almacenamiento de
Actions de la cuenta propietaria del repositorio.

```bash
gh api repos/dan1elsaenz/ie0411-proyecto/actions/artifacts \
    --jq '.artifacts[] | [.name, (.size_in_bytes / 1048576 | floor | tostring) + " MB", .created_at] | @tsv'
```

## Cierre del proyecto

Al finalizar el curso, cada integrante debe desregistrar su runner y retirar
la tarea de cron en `merry`. El token para `config.sh remove` se genera con:

```bash
gh api -X POST repos/dan1elsaenz/ie0411-proyecto/actions/runners/remove-token --jq .token
```

En `merry`, cada integrante ejecuta:

```bash
cd ~/actions-runner
./config.sh remove --token <TOKEN>
crontab -l | grep -v runner_keepalive | crontab -
```
