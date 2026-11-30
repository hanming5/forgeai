# Guía de Inicio Rápido - ForgeAI

ForgeAI es un framework de Deep Learning de alto rendimiento diseñado específicamente para MQL5. Permite la creación, entrenamiento y despliegue de modelos neuronales directamente en MetaTrader 5.

## Requisitos
- MetaTrader 5 (Build 4000 o superior recomendado).
- Conocimientos básicos de MQL5 y redes neuronales.

## Instalación
1. Descarga el repositorio de GitHub.
2. Copia la carpeta `ForgeAI` en el directorio `MQL5/Include/`.
3. Incluye el framework en tu proyecto:
   ```cpp
   #include <ForgeAI/ForgeAI.mqh>
   ```

## Tu Primera Red Neuronal
Para crear un modelo, utilizamos la clase `CSequential`. Aquí hay un ejemplo de una red para clasificación binaria:

```cpp
// 1. Instanciar el modelo
CSequential *model = new CSequential();

// 2. Añadir capas
model.Add(new CDenseLayer(10, "relu"));    // Capa de entrada (10 neuronas)
model.Add(new CDenseLayer(5, "relu"));     // Capa oculta
model.Add(new CDenseLayer(1, "sigmoid"));  // Capa de salida

// 3. Compilar
model.Compile("adam", "mse");

// 4. Entrenar
matrix x_train, y_train;
// ... cargar datos ...
model.Fit(x_train, y_train, 100, 32);

// 5. Predecir
vector inputs = {0.5, 0.2, ...};
vector result = model.Predict(inputs);
```

## Arquitectura
ForgeAI está dividido en varios módulos:
- **Core**: Motores de ejecución y grafos.
- **Layers**: Capas Densas, Softmax, Activaciones.
- **Optimizers**: Adam, SGD, RMSProp.
- **Metrics**: Accuracy, Precision, Recall.
- **Losses**: MSE, BinaryCrossEntropy, CategoricalCrossEntropy.
