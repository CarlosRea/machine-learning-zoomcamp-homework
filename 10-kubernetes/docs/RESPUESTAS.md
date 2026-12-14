# Respuestas HW10 — cohort 2026

## Estado de comprobación

La predicción se ha obtenido ejecutando la API oficial con Python 3.11.15 y el `uv.lock` del curso, usando una petición HTTP real y el cliente oficial `q6_test.py`. El resultado es `conversion_probability = 0.769799` y `conversion = true`.

La comprobación inicial es de Python en Linux x86_64. El script de la tarea debe completar Docker y Kubernetes en tu Codespace y registrar las versiones reales. La comprobación inicial de Python no se presenta como una ejecución dentro de Codespaces.

## Preguntas

| Pregunta | Qué introducir | Explicación |
|---|---|---|
| Q1 | **0.770** | `0.769799` redondeado a tres decimales. El `0.0` de la introducción ilustra el esquema; no es el resultado del modelo. |
| Q2 | Salidas reales de `kind --version` y `kubectl version --client` | Está en `results/versions.txt` después de ejecutar. Es un diagnóstico del entorno y no una opción de versión puntuable. |
| Q3 | **Pod** | Es la unidad mínima desplegable de Kubernetes; puede contener uno o varios contenedores relacionados. |
| Q4 | **ClusterIP** | Es el tipo del Service llamado `kubernetes` en el clúster kind recién creado. |
| Q5 | **kind load docker-image** | Carga una imagen del Docker anfitrión en los nodos de kind. |
| Q6 | **9696** | Es el `containerPort` del manifiesto. El puerto externo local de las pruebas no cambia esta respuesta. |
| Q7 | **app: subscription** | El selector del Service coincide con las etiquetas de los Pods del Deployment. |
| Q8 | **3** | Es el `maxReplicas` declarado en `hpa.yaml`, no un recuento obtenido en una prueba de carga. |

Comando completo de Q5:

```bash
kind load docker-image zoomcamp-model:2026-hw10 --name mlzoomcamp-2026
```

## Q9 — reflexión propuesta

La pregunta pide una idea práctica aprendida. Este borrador se puede adaptar; describe un aprendizaje y no afirma que se haya observado un escalado que todavía no se ha probado:

> A practical takeaway is that I can test an ML deployment inside GitHub Codespaces using kind, without creating a managed Kubernetes cluster. Deployments manage the application Pods, while a ClusterIP Service provides a stable endpoint selected by labels. I can validate the API through port-forwarding and keep resource requests and autoscaling limits in version-controlled YAML files.

## Campos adicionales del formulario

- URL del homework: la carpeta publicada `10-kubernetes` de tu repositorio.
- Tiempo dedicado a clases y tarea: tus tiempos reales.
- Aprendizaje en público: un enlace solo si has publicado la entrada.
- Contribución FAQ: solo si has realizado alguna.

La pregunta de reflexión aparece en la configuración con cero puntos. No sustituye a los pasos prácticos de despliegue.

## Fuentes

- [Enunciado completo 2026, referencia fija](https://github.com/DataTalksClub/machine-learning-zoomcamp/blob/f5c2dce89d462d8086fc42798d51a042fb7f3c65/cohorts/2026/homework/10-kubernetes/homework.md)
- [Formulario público de la tarea](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/homework)
- [Configuración del formulario y plazo](https://github.com/DataTalksClub/machine-learning-zoomcamp/blob/f5c2dce89d462d8086fc42798d51a042fb7f3c65/cohorts/2026/homework/10-kubernetes/homework.yaml)
