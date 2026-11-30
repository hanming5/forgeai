# Capas (Layers) en ForgeAI

ForgeAI ofrece una variedad de capas para construir arquitecturas complejas.

## CDenseLayer
La capa completamente conectada (Dense) es la base de la mayoría de las redes neuronales.

### Parámetros:
- `units`: Número de neuronas en la capa.
- `activation`: Función de activación (opcional).

```cpp
CDenseLayer(int units, string activation = "none");
```

## Funciones de Activación Soportadas:
- `"relu"`: Rectified Linear Unit.
- `"sigmoid"`: Sigmoide (ideal para clasificación binaria).
- `"tanh"`: Tangente Hiperbólica.
- `"softmax"`: Para clasificación multiclase.
- `"none"`: Sin activación (lineal).

## Agregando Capas al Modelo
```cpp
model.Add(new CDenseLayer(128, "relu"));
model.Add(new CDenseLayer(64, "relu"));
model.Add(new CDenseLayer(10, "softmax"));
```
