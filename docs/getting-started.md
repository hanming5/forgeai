# Guía de Inicio Rápido — ForgeAI (v0.5.0)

ForgeAI es un framework de Deep Learning de alto rendimiento escrito 100% en MQL5. Permite la creación, entrenamiento, validación y despliegue de redes neuronales (Densas, Recurrentes LSTM/GRU, Convolucionales 1D y Grafos DAG) directamente dentro de MetaTrader 5 sin dependencias de Python ni DLLs.

## Requisitos
- MetaTrader 5 (Build 4000 o superior recomendado).
- Conocimientos básicos de MQL5 y redes neuronales.

## Instalación
1. Copia la carpeta `ForgeAI` en el directorio `MQL5/Include/`.
2. Incluye el framework en tu proyecto de MetaTrader 5:
   ```mql5
   #include <ForgeAI/ForgeAI.mqh>
   ```

## Tu Primera Red Neuronal en MQL5
Para crear un modelo secuencial, utilizamos la clase `CSequential`. Ejemplo de clasificación binaria:

```mql5
#include <ForgeAI/ForgeAI.mqh>

void OnStart()
{
   // 1. Instanciar el modelo secuencial
   CSequential *model = new CSequential();

   // 2. Añadir capas neuronales (Densas con activación ReLU y Sigmoide)
   model->Add(new CDenseLayer(10, AF_RELU, INIT_GLOROT_UNIFORM, "dense1"));
   model->Add(new CDenseLayer(5,  AF_RELU, INIT_GLOROT_UNIFORM, "dense2"));
   model->Add(new CDenseLayer(1,  AF_SIGMOID, INIT_GLOROT_UNIFORM, "output"));

   // 3. Compilar con optimizador Adam, función de pérdida MSE y métrica Accuracy
   model->Compile(new CAdam(0.005), new CMSE(), new CAccuracy());
   model->Build(10); // Tamaño del vector de entrada (10 atributos)

   // 4. Entrenar con matrices nativas MQL5
   matrix X_train, Y_train;
   // ... cargar o preparar matrices de datos ...
   model->Fit(X_train, Y_train, 32, 100, 0.2); // Batch size 32, 100 épocas, 20% validación

   // 5. Realizar predicción de baja latencia
   vector input_live = {0.5, 0.2, 0.1, -0.4, 0.8, 0.3, 0.0, 0.12, -0.05, 0.6};
   vector result;
   model->Predict(input_live, result);

   Print("Predicción de compra/salida: ", result[0]);

   delete model;
}
```

## Arquitectura Modular de ForgeAI
- **Core**: Motores de ejecución matricial, activaciones, inicializadores, autodiferenciación e IO cifrado v3.
- **Layers**: Capas Densas, Dropout, Softmax, LSTM, GRU, Conv1D, MaxPool1D.
- **Models**: `CSequential` (apilado) y `CModel` (Grafo DAG funcional multi-entrada/multi-salida).
- **Optimizers**: Adam, AdamW, SGD (con momento), RMSProp.
- **Losses**: MSE, MAE, BinaryCrossEntropy, CategoricalCrossEntropy.
- **Metrics**: Accuracy (binario), CategoricalAccuracy (argmax), RSquared.
- **Inference**: `CInferenceEngine` para ejecución ultra-rápida (~1.8 µs) en `OnTick()`.
