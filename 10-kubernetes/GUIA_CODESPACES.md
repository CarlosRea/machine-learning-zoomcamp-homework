# HW10 2026 en GitHub Codespaces

## Entorno y resultado esperado

Esta versión está preparada para el Codespace del repositorio `CarlosRea/machine-learning-zoomcamp-homework`. Utiliza el Docker de ese entorno para construir la API y crear un clúster local de Kubernetes con kind.

La respuesta del modelo oficial ya se comprobó con Python 3.11.15 y el archivo de dependencias del curso:

```json
{
  "conversion_probability": 0.769799,
  "conversion": true
}
```

Por tanto, Q1 es **0.770**. La comprobación de preparación fue una ejecución HTTP local en Linux x86_64; no es una ejecución de Docker/kind en tu Codespace. El script generará esa evidencia real en `results/`.

## 1. Subir y extraer el ZIP en el Codespace

Descarga `HW10_Kubernetes_2026_Codespaces.zip`. Abre el Codespace en el que ya trabajas con este repositorio y sube el ZIP a la raíz del proyecto desde el explorador de archivos de VS Code web, usando **Upload / Cargar** o arrastrándolo al explorador.

La raíz debe mostrar las carpetas de las otras tareas, por ejemplo `05-deployment` y `09-serverless`, junto al ZIP.

En la terminal del Codespace:

```bash
cd /workspaces/machine-learning-zoomcamp-homework
python3 -m zipfile -e HW10_Kubernetes_2026_Codespaces.zip .
cd 10-kubernetes
```

Si tu espacio de trabajo usa otra ruta, entra en la raíz que contiene las tareas y ejecuta la extracción allí.

El ZIP contiene únicamente `10-kubernetes/`. Si ya habías extraído la versión anterior, guarda cualquier cambio propio o resultado que quieras conservar antes de sustituir esa carpeta. No vuelvas a clonar el repositorio dentro del Codespace abierto.

## 2. Comprobar Docker e instalar kind/kubectl

```bash
docker info
bash scripts/install-tools.sh
bash scripts/preflight.sh
```

La imagen predeterminada de Codespaces incluye Docker-in-Docker. Si Docker ya funcionó en HW09, continúa con ese entorno. No es necesario reconstruir el Codespace cuando `docker info` funciona.

El instalador detecta la arquitectura nativa y descarga kind v0.33.0 y kubectl v1.37.0 con verificación de sus checksums. Los guarda en `.tools/bin/` dentro del proyecto; los scripts los encuentran automáticamente. La imagen estándar de Codespaces usa x86-64 y seleccionará AMD64. No fuerces otra plataforma en Docker.

El preflight comprueba Docker, arquitectura, puerto libre, espacio de almacenamiento, memoria disponible y posibles recursos anteriores de esta tarea. Tiene en cuenta límites de memoria del contenedor cuando están disponibles. Los mínimos prácticos del laboratorio son 6 GiB libres de disco y 2 GiB de RAM disponible.

La instancia habitual de 2 cores y 8 GB de RAM es un punto de partida razonable para este laboratorio pequeño si dispone de recursos libres. No necesitas cambiar a una máquina mayor de entrada.

## 3. Ejecutar el homework

```bash
bash scripts/run.sh
```

El script verifica los archivos de referencia, construye la imagen, ejecuta el cliente oficial contra Docker, crea el clúster `mlzoomcamp-2026`, carga la imagen y aplica Deployment, Service e HPA. Después vuelve a ejecutar el cliente mediante el Service y compara las respuestas.

Al terminar:

```bash
cat results/run-status.txt
cat results/ANSWERS.md
```

El estado final debe comenzar por **SUCCESS**. Los archivos principales son:

| Archivo | Contenido |
|---|---|
| `results/environment.json` | Entorno detectado y arquitectura, sin credenciales |
| `results/versions.txt` | Versiones reales de Docker, kind y kubectl |
| `results/docker-response.json` | Predicción desde Docker |
| `results/kubernetes-response.json` | Predicción desde Kubernetes |
| `results/docker-q6.txt` y `kubernetes-q6.txt` | Salidas del cliente oficial |
| `results/pods.json`, `deployment.json`, `service.json`, `hpa.json` | Recursos observados en el clúster |
| `results/ANSWERS.md` | Respuestas de esa ejecución |
| `answers_hw10_2026.json` | Respuestas y alcance de la validación |

El script registra Codespaces cuando `CODESPACES=true`. Esto identifica el entorno de ejecución; no consulta tu cuota ni tu facturación.

Si el puerto 19696 está ocupado:

```bash
HW10_PORT=19697 bash scripts/run.sh
```

El puerto del contenedor continúa siendo 9696, que es la respuesta de Q6. El script detiene el contenedor temporal y el port forwarding al terminar; conserva el clúster para poder inspeccionarlo.

## 4. Abrir la API en el navegador (opcional)

Después de una ejecución correcta, desde `10-kubernetes`:

```bash
bash scripts/serve.sh
```

Deja esa terminal abierta. En la pestaña **Ports / Puertos**:

1. Añade el puerto **19696**, si no aparece automáticamente.
2. Mantén su visibilidad **Private / Privado**.
3. Pulsa **Open in Browser / Abrir en el navegador**.
4. Añade `/docs` al final de la URL para ver la interfaz de FastAPI, o `/health` para comprobar el estado.

Las pruebas automáticas usan localhost dentro del Codespace; no hay que sustituir sus URLs por la dirección del navegador. La ruta raíz `/` puede devolver 404: la API define `/health`, `/predict` y `/docs`.

Para otro puerto local, utiliza la misma variable:

```bash
HW10_PORT=19697 bash scripts/serve.sh
```

Pulsa **Ctrl+C** cuando termines la vista previa.

## 5. Respuestas

| Pregunta | Respuesta |
|---|---|
| Q1 | **0.770** |
| Q2 | Salidas reales de kind y kubectl de `results/versions.txt` |
| Q3 | **Pod** |
| Q4 | **ClusterIP** |
| Q5 | **kind load docker-image** |
| Q6 | **9696** |
| Q7 | **app: subscription** |
| Q8 | **3** |
| Q9 | Reflexión; borrador debajo y en `docs/RESPUESTAS.md` |

Propuesta para Q9:

> A practical takeaway is that I can test an ML deployment inside GitHub Codespaces using kind, without creating a managed Kubernetes cluster. Deployments manage the application Pods, while a ClusterIP Service provides a stable endpoint selected by labels. I can validate the API through port-forwarding and keep resource requests and autoscaling limits in version-controlled YAML files.

La pregunta Q2 es un registro del entorno. No inventes versiones: el script recoge las que se ejecutan. La pregunta Q8 evalúa `maxReplicas: 3`; el número de réplicas observado durante una prueba de carga no se califica. Si el HPA muestra `<unknown>`, le falta una fuente de métricas para escalar por CPU. Instalar metrics-server y probar carga son ampliaciones opcionales.

## 6. Guardar y subir al repositorio

Desde la raíz del proyecto en Codespaces:

```bash
cd /workspaces/machine-learning-zoomcamp-homework
git status --short
git branch --show-current
git add 10-kubernetes
git diff --cached --stat
git commit -m "Complete homework 10: Kubernetes in GitHub Codespaces"
git push origin HEAD
```

El último comando sube la rama actual. Si estás en `main`, como en el repositorio revisado, la URL de entrega será:

https://github.com/CarlosRea/machine-learning-zoomcamp-homework/tree/main/10-kubernetes

Si trabajas en otra rama, entrega la URL que corresponda a esa rama o integra tus cambios antes de usar la URL de `main`. Comprueba en GitHub que la carpeta y sus resultados están publicados.

Solo se añade `10-kubernetes`, por lo que el ZIP que subiste a la raíz no entra en ese commit. Las reglas del proyecto excluyen herramientas descargadas, entornos virtuales, kubeconfig y logs detallados.

Formulario de entrega:

https://datatalks.club/courses/ml-zoomcamp-2026/homework/hw10

También puedes entrar desde [la tarea del módulo](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/homework). Debes iniciar sesión para enviar. El plazo publicado es **14/12/2026 a las 23:00 UTC**, equivalente a **00:00 del 15/12 en Madrid**. Introduce tiempos de dedicación y enlaces de publicaciones reales.

## 7. Coste y finalización

No necesitas crear infraestructura adicional para Kubernetes. La práctica consume el tiempo de cómputo y almacenamiento de tu Codespace. Puede salirte sin coste adicional si te queda cuota incluida en GitHub.

| Plan personal GitHub | Cómputo incluido al mes | Almacenamiento |
|---|---:|---:|
| Free | 120 core-hours | 15 GB-mes |
| Pro | 180 core-hours | 20 GB-mes |

En una instancia de 2 cores, una hora real consume 2 core-hours: esas franquicias equivalen a 60 o 90 horas reales si todavía estuvieran completas. Las tareas anteriores consumen la misma cuota mensual. No se ha consultado tu plan, consumo ni saldo.

Después de guardar/subir los resultados, elimina únicamente el clúster del laboratorio:

```bash
cd /workspaces/machine-learning-zoomcamp-homework/10-kubernetes
bash scripts/cleanup.sh
```

El script conserva los resultados y la imagen Docker. Después utiliza **Stop codespace / Detener Codespace**. Cerrar la pestaña del navegador no lo detiene inmediatamente. Un Codespace detenido conserva almacenamiento; borrarlo es una operación distinta, apropiada solo cuando ya hayas guardado lo que necesitas y no quieras conservar ese entorno.

## Problemas habituales

| Situación | Siguiente paso |
|---|---|
| Docker no existe o no responde | Comprueba `docker info` y `docker context ls`. En un Codespace con configuración personalizada puede faltar Docker-in-Docker. La imagen universal predeterminada lo incluye. |
| Docker funciona pero localhost no conecta | Comprueba si una configuración personalizada está usando el socket de un daemon fuera del devcontainer. Este flujo requiere Docker local, como el Docker-in-Docker predeterminado. |
| `DOCKER_DEFAULT_PLATFORM` incompatible | Usa `unset DOCKER_DEFAULT_PLATFORM` en esa terminal y vuelve a ejecutar. El proyecto construye para la arquitectura detectada. |
| Poco espacio | Revisa el almacenamiento y tus archivos/imágenes de prácticas anteriores. El script no realiza limpiezas globales. |
| Puerto ocupado | Utiliza `HW10_PORT=19697`. |
| HPA `<unknown>` | Falta una fuente de métricas; para Q8 se entrega el máximo declarado, 3. |
| Preview no responde después del test | Ejecuta `bash scripts/serve.sh`; la prueba automática ya cerró su port forwarding. |
| La API devuelve 404 en el navegador | Abre `/docs` o `/health`; la ruta raíz no está definida. |
| Se detuvo o reconstruyó el Codespace | Comprueba Docker y el clúster; vuelve a ejecutar el script para recopilar evidencias actuales. Un rebuild puede cambiar el estado del runtime. |

## Referencias

- [Configuración oficial de la imagen universal](https://github.com/devcontainers/images/blob/main/src/universal/.devcontainer/devcontainer.json)
- [Ports de Codespaces](https://docs.github.com/en/codespaces/developing-in-a-codespace/forwarding-ports-in-your-codespace)
- [Uso incluido por plan](https://docs.github.com/en/billing/reference/product-usage-included)
- [Ciclo de vida de Codespaces](https://docs.github.com/en/codespaces/about-codespaces/understanding-the-codespace-lifecycle)
- [Enunciado HW10 2026](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/homework)
