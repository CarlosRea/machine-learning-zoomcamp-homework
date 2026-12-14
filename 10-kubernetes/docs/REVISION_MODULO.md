# Revisión del módulo 10 y adaptación a GitHub Codespaces

Revisión de los materiales publicados el 14 de diciembre de 2026: diez secciones textuales, workshop actualizado, enunciado y manifiestos de HW10 2026 y preguntas públicas del formulario. Esta revisión no equivale a haber reproducido todos los vídeos ni sus despliegues.

## Tres ejemplos con objetivos distintos

La [portada del módulo](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes) advierte de que parte del contenido original está desactualizado y remite al workshop. También indica que no es necesario ver todos los vídeos y destaca 10.5 y 10.8 como material que puede seguir siendo útil.

| Material | Qué sirve | Para qué usarlo |
|---|---|---|
| Vídeos originales | Clasificador de ropa con TensorFlow Serving y gateway Flask | Arquitectura, separación de responsabilidades, conceptos Kubernetes |
| Workshop actualizado | Clasificador de ropa ONNX con FastAPI | Flujo práctico de imagen Docker, kind, probes y HPA |
| Tarea de 2026 | Conversión de leads, reutilizando la API de HW5 | Proyecto y preguntas que hay que entregar |

Para la entrega actual no hay que convertir un modelo TensorFlow, descargar un modelo de ropa ni desplegar el modelo capilar de HW9. Los nombres, puertos y réplicas válidos proceden de `cohorts/2026/homework/10-kubernetes/`.

## Todas las secciones

| Sección | Qué enseña | Aplicación a HW10 2026 |
|---|---|---|
| [10.1 — Overview](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/01-overview) | Un gateway prepara la petición y un servidor separado realiza inferencia; ambos pueden dimensionarse por separado. | Contexto. La tarea usa una API única y ligera. |
| [10.2 — TensorFlow Serving](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/02-tensorflow-serving) | Exportar a SavedModel, servirlo en Docker y llamar por gRPC. | No hay que reproducirlo para esta entrega. |
| [10.3 — Preprocessing service](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/03-preprocessing) | Convertir un notebook en un gateway Flask y preparar los mensajes del modelo. | La idea de preservar el preprocesamiento sí aplica; el código de imágenes no. |
| [10.4 — Docker Compose](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/04-docker-compose) | Conectar varios contenedores por nombres de servicio. | Útil como concepto; Compose no es requisito de la tarea. |
| [10.5 — Introducción a Kubernetes](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/05-kubernetes-intro) | Nodos, Pods, Deployments, Services y escalado. | Base conceptual para comprender Q3–Q8. |
| [10.6 — Servicio sencillo](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/06-kubernetes-simple-service) | Crear kind, cargar una imagen, declarar el Deployment y acceder al servicio. | Patrón directamente relacionado con la tarea. Adaptar versiones y arquitectura. |
| [10.7 — TensorFlow en Kubernetes](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/07-kubernetes-tf-serving) | Desplegar dos componentes y comunicarlos mediante Services y DNS. | Ampliación. HW10 no exige reproducir ambos componentes. |
| [10.8 — EKS](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/08-eks) | Crear infraestructura AWS y publicar imágenes en ECR. | No es una parte obligatoria del homework vigente. El clúster local de kind basta para la tarea. |
| [10.9 — Summary](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/09-summary) | Recapitular la arquitectura y alternativas. | Contexto general; algunas referencias pertenecen a tareas antiguas. |
| [10.10 — Explore more](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/10-explore-more) | Otros entornos Kubernetes y ampliaciones. | Opcional. |

## Qué conservar del workshop

El [workshop de Kubernetes y ONNX](https://github.com/DataTalksClub/machine-learning-zoomcamp/blob/f5c2dce89d462d8086fc42798d51a042fb7f3c65/10-kubernetes/workshop/README.md) ofrece un flujo útil: probar la API, construir la imagen, cargarla en kind, declarar los recursos y observar el resultado. También introduce health checks y gestión de recursos.

Sus comandos Linux descargan binarios AMD64 y su ejemplo usa otra aplicación. El proyecto detecta la arquitectura del Codespace y descarga los binarios que corresponden. No se deben trasladar a esta tarea sus valores `clothing-classifier`, puerto 8080, NodePort 30080 o HPA de 2–10 réplicas: la tarea de 2026 tiene sus propios valores.

El workshop termina utilizando port forwarding para probar el servicio localmente. HW10 2026 lo especifica de forma directa con un Service ClusterIP, por lo que no hace falta añadir MetalLB, un Ingress ni un balanceador externo.

## Qué se entrega realmente

El [enunciado de 2026](https://github.com/DataTalksClub/machine-learning-zoomcamp/blob/f5c2dce89d462d8086fc42798d51a042fb7f3c65/cohorts/2026/homework/10-kubernetes/homework.md) pide construir la imagen de HW5, ejecutar el cliente, crear un clúster kind con nombre, cargar la imagen, aplicar Deployment/Service/HPA y probar la misma API desde Kubernetes. Las probabilidades deben coincidir con una tolerancia de 0,005.

| Requisito | Adaptación del proyecto |
|---|---|
| API de leads oficial | Snapshot exacto en `app/`, con modelo y dependencias congelados |
| Imagen `zoomcamp-model:2026-hw10` | Mismo nombre y tag |
| Clúster `mlzoomcamp-2026` | Mismo nombre; kubeconfig propio |
| Deployment `subscription` | Mismo manifiesto |
| Service ClusterIP | Mismo manifiesto; acceso con localhost port-forward |
| Puerto del contenedor 9696 | Conservado; el puerto local 19696 solo evita colisiones |
| HPA mínimo 1/máximo 3 | Mismo manifiesto; carga y metrics-server opcionales |
| Registrar versiones | Salidas reales guardadas durante la ejecución |

## Conceptos útiles para entender las respuestas

Un **Pod** es la unidad mínima que Kubernetes despliega y administra. Un **Deployment** mantiene el estado deseado de sus Pods y gestiona actualizaciones. Un **Service** ofrece un acceso estable a Pods seleccionados por etiquetas; que coincidan las etiquetas es esencial para que el tráfico encuentre la aplicación.

En kind, el nodo es un contenedor Docker que ejecuta los componentes de Kubernetes. La imagen construida en el Docker del anfitrión debe cargarse en el entorno de los nodos con `kind load docker-image`.

El **HPA** ajusta el número de réplicas de una aplicación según métricas. El escalado de nodos es otra función distinta. Aplicar un HPA con límites no demuestra que haya escalado: hacen falta métricas y demanda suficiente, y hay que observarlo. La pregunta 8 evalúa únicamente `maxReplicas: 3`.

Estas distinciones corrigen simplificaciones del material antiguo sin cambiar los valores exigidos por la tarea.

## Qué significa «local» en Codespaces

El Codespace es el entorno de desarrollo y kind ejecuta el clúster mediante su Docker local. La imagen predeterminada de Codespaces incluye Docker-in-Docker; si `docker info` funciona, se puede continuar en el Codespace existente. No hay que crear un servicio Kubernetes gestionado.

La API se prueba dentro de la terminal con `127.0.0.1:19696`. Para verla en el navegador, `bash scripts/serve.sh` mantiene el port forwarding de Kubernetes; después se abre el puerto 19696 desde la pestaña **Ports**, conservando su visibilidad **Private**. La dirección del navegador es la URL que genera Codespaces, mientras que los scripts continúan usando localhost.

Codespaces consume la cuota de cómputo y almacenamiento de GitHub. Detenerlo al terminar corta el cómputo, pero el almacenamiento persiste mientras exista. Antes de eliminar un Codespace, hay que guardar y subir los archivos que se quieran conservar.

## Fuentes adicionales

- [Kubernetes Pods](https://kubernetes.io/docs/concepts/workloads/pods/)
- [Kubernetes Services](https://kubernetes.io/docs/concepts/services-networking/service/)
- [Horizontal Pod Autoscaling](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
- [kind quick start](https://kind.sigs.k8s.io/docs/user/quick-start/)
- [kind rootless](https://kind.sigs.k8s.io/docs/user/rootless/)

- [Imagen predeterminada de Codespaces](https://github.com/devcontainers/images/blob/main/src/universal/.devcontainer/devcontainer.json)
- [Port forwarding en Codespaces](https://docs.github.com/en/codespaces/developing-in-a-codespace/forwarding-ports-in-your-codespace)
- [Uso incluido por plan](https://docs.github.com/en/billing/reference/product-usage-included)
