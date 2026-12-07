# Homework 09 - Serverless Deep Learning

Machine Learning Zoomcamp 2026 - DataTalksClub

## Objective

In this homework, I explored how to deploy a deep learning
model using ONNX Runtime, Docker and an AWS Lambda-compatible
environment.

The model is a binary image classifier that predicts whether
a person has straight hair.

I completed the entire homework locally in GitHub Codespaces,
without deploying any resources to AWS.

## Environment

| Component | Version |
|-----------|---------|
| Environment | GitHub Codespaces |
| Architecture | Linux AMD64 |
| Python | 3.13.17 |
| uv | 0.13.5 |
| NumPy | 2.3.3 |
| ONNX Runtime | 1.23.2 |
| Pillow | 11.3.0 |
| Docker | 29.8.0 |
| Execution provider | CPUExecutionProvider |

## Project structure

- `prepare.py`: Download and verify the reference assets.
- `solve.py`: Inspect the model and run local inference.
- `lambda_function.py`: AWS Lambda-compatible prediction handler.
- `Dockerfile`: Container configuration.
- `invoke.py`: Invoke the Lambda container and validate its response.
- `smoke_test.py`: Basic prediction test.
- `asset_manifest.json`: Reference asset checksums.
- `requirements.txt`: Local Python dependencies.
- `requirements-lambda.txt`: Container dependencies.
- `local_results.json`: Local execution results.
- `container_response.json`: Container execution results.
- `answers_hw09_2026.json`: Homework answers.

## 1. Environment setup

I created an isolated Python environment using uv.

```bash
uv python install 3.13
uv venv --python 3.13 .venv
source .venv/bin/activate
uv pip install -r requirements.txt
```

## 2. Model and image preparation

I used the reference ONNX model provided by the course,
rather than exporting a new model from the previous module.

```bash
python prepare.py
```

The following assets were downloaded:

| File | Size (bytes) | SHA-256 verification |
|------|-------------:|---------------------|
| hair_classifier_v1.onnx | 10,337 | Passed |
| hair_classifier_v1.onnx.data | 80,355,328 | Passed |
| sample.jpeg | 398,272 | Passed |

All three files matched the checksums in the official
asset manifest.

## 3. ONNX model inspection - Question 1

I inspected the model input and output nodes using
ONNX Runtime.

The model interface is:

- Input name: `input`
- Input shape: `(batch, 3, 200, 200)`
- Input type: `float32`
- Output name: `output`

**Answer: output**

## 4. Image preprocessing - Questions 2 and 3

The preprocessing pipeline consists of:

1. Converting the image to RGB.
2. Resizing it to 200 x 200 using bilinear interpolation.
3. Converting pixel values to float32.
4. Scaling pixel values by dividing by 255.
5. Applying channel-wise normalization.
6. Transposing the image from HWC to CHW.
7. Adding the batch dimension.

The normalization parameters are:

```python
mean = [0.485, 0.456, 0.406]
std = [0.229, 0.224, 0.225]
```

The resulting tensor has shape:

```text
(1, 3, 200, 200)
```

The first normalized value of the red channel was:

```text
tensor[0, 0, 0, 0] = -1.056169271469
```

**Question 2: 200x200**

**Question 3: -1.056**

## 5. Local inference - Question 4

I executed the reference model using ONNX Runtime
with the CPU execution provider.

```bash
python solve.py
python smoke_test.py
```

The raw output probability was:

```text
0.727696657181
```

The smoke test returned:

```python
{
    'straight_probability': 0.727697,
    'straight': True
}
```

The model predicted straight hair with a probability
of approximately 72.77%.

**Answer: 0.728**

## 6. Docker configuration - Question 5

I used the Lambda-compatible Dockerfile provided
by the course.

The base image is:

```dockerfile
FROM public.ecr.aws/lambda/python:3.13@sha256:0fc65c4c9bace18ce7cb5b670119b847140a9c1c45f2b24d06ce4e35bef0a9be
```

The image includes the Python dependencies, the ONNX model,
its external weights and the Lambda handler.

I built the Docker image using:

```bash
docker build -t mlzoomcamp-2026-serverless .
```

The build completed successfully.

| Build information | Result |
|-------------------|--------|
| Build time | 89 seconds |
| Disk usage | 1.26 GB |
| Content size | 352 MB |

**Answer: public.ecr.aws/lambda/python:3.13**

## 7. Lambda container invocation - Question 6

I started the container locally:

```bash
docker run -d --rm \
  --name mlzoomcamp-hw09 \
  -p 127.0.0.1:9000:8080 \
  mlzoomcamp-2026-serverless
```

I then invoked the Lambda function through its local
HTTP endpoint.

```bash
python invoke.py
```

The decoded response body was:

```json
{
  "straight_probability": 0.727697,
  "straight": true
}
```

The Lambda handler returned status code 200.

I compared the container prediction with the local
ONNX inference result.

| Execution | Probability |
|-----------|------------:|
| Local ONNX Runtime | 0.727696657181 |
| Lambda container | 0.727697 |
| Absolute difference | 0.000000342819 |

Both executions produced the same prediction to three
decimal places. The small difference is consistent with
the rounding performed by the handler.

After completing the test, I stopped the container.

```bash
docker stop mlzoomcamp-hw09
```

**Answer: 0.728**

## 8. Homework answers

| Question | Answer |
|----------|--------|
| Q1 | output |
| Q2 | 200x200 |
| Q3 | -1.056 |
| Q4 | 0.728 |
| Q5 | public.ecr.aws/lambda/python:3.13 |
| Q6 | 0.728 |

## 9. Conclusions

One of the main takeaways from this module was the
importance of keeping the model preprocessing consistent
between development and deployment environments.

Using ONNX Runtime makes it possible to serve a deep
learning model without installing the original training
framework in the inference environment.

Docker provides a reproducible environment containing
the model, dependencies and inference code.

I also learned that AWS Lambda-compatible applications
can be tested locally before deploying them to the cloud.

In this experiment, I verified that local inference and
containerized inference produced equivalent results,
without creating any AWS resources.

## References

- [Machine Learning Zoomcamp - Module 9](https://github.com/DataTalksClub/machine-learning-zoomcamp/tree/main/09-serverless)
- [Serverless Deployment Workshop](https://github.com/DataTalksClub/machine-learning-zoomcamp/tree/main/09-serverless/workshop)
- [Homework 09 - 2026](https://github.com/DataTalksClub/machine-learning-zoomcamp/blob/main/cohorts/2026/homework/09-serverless/homework.md)
- [ONNX Runtime](https://onnxruntime.ai/)

The reference model, asset manifest, Lambda handler,
Dockerfile and pinned dependencies are provided by
DataTalksClub.
