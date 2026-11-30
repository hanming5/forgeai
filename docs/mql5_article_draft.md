# ForgeAI: Un Framework de Deep Learning Nativo para MQL5 (v0.5.0)

## Introducción

En el trading algorítmico moderno, el aprendizaje profundo permite capturar patrones no lineales en series temporales financieras. Sin embargo, la integración tradicional mediante sockets o DLLs con bibliotecas externas de Python (PyTorch/TensorFlow) suele introducir latencia de comunicación, complejidad de despliegue y riesgos de fallo durante la ejecución en tiempo real.

**ForgeAI** resuelve este problema al ofrecer un framework de Deep Learning de alto rendimiento escrito 100% en MQL5. Permite construir, entrenar, validar y desplegar modelos neuronales (Densas, Recurrentes LSTM/GRU, Convolucionales 1D y Grafos DAG) directamente dentro de MetaTrader 5 sin dependencias externas ni DLLs.

## Arquitectura de ForgeAI

ForgeAI sigue una arquitectura modular inspirada en Keras y PyTorch, adaptada para aprovechar las funciones matriciales nativas de MetaTrader 5:

### Componentes Clave:
1. **Core Engine**: Operaciones matriciales seguras con verificación `ContainNonFinite`, autodiferenciación de grafos y serialización binaria cifrada v3 (`SecureIO`).
2. **Capas Neuronales**: `CDenseLayer`, `CDropoutLayer`, `CSoftmaxLayer` (matriz Jacobiana), `CLSTMLayer`, `CGRULayer` y `CConv1DLayer` / `CMaxPool1DLayer`.
3. **Optimizadores**: Implementaciones optimizadas de `CSGD` (con momento), `CAdam`, `CAdamW` y `CRMSProp`.
4. **Funciones de Pérdida y Métricas**: `CMSE`, `CMAE`, `CBinaryCrossEntropy`, `CCategoricalCrossEntropy`, `CAccuracy`, `CCategoricalAccuracy`, `CRSquared`.
5. **Inferencia en Tiempo Real**: `CInferenceEngine` congela grafos de modelos para predicciones en `OnTick()` con latencia de ~1.8 microsegundos por llamada.

## Ejemplo de Código MQL5

```mql5
#include <ForgeAI/ForgeAI.mqh>

// 1. Crear arquitectura multiclase (BUY / SELL / HOLD)
CSequential *model = new CSequential();
model.Add(new CLSTMLayer(16, 10, 4, false, INIT_GLOROT_UNIFORM, "lstm1"));
model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM, "dense1"));
model.Add(new CDenseLayer(3,  AF_LINEAR, INIT_GLOROT_UNIFORM, "logits"));
model.Add(new CSoftmaxLayer("softmax"));

// 2. Compilar modelo
model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());
model.Build(40); // 10 timesteps x 4 atributos

// 3. Entrenar sin sesgo de anticipación
model.SetTemporalSplit(true);
matrix inputs, targets;
// ... (Carga de datos) ...
model.Fit(inputs, targets, 32, 50, 0.2);

// 4. Inferencia ultrarrápida en OnTick()
CInferenceEngine engine;
engine.Freeze(model);

vector live_input, probs;
engine.PredictFastVector(live_input, probs);
```

## Por qué usar ForgeAI

1. **Latencia ~1.8 µs**: Al ser código nativo ejecutado en la misma memoria del terminal, las predicciones toman microsegundos.
2. **Cero Dependencias**: Sin Python, sin DLLs, sin servidores web ni ONNX external.
3. **Validación Antifugas**: Validador `CPurgedKFold` con ventanas de purga y embargo para evitar sobreajuste en series financieras.

## Repositorio Oficial
- **GitHub**: [https://github.com/ikhode/forgeai](https://github.com/ikhode/forgeai)
- **MQL5 Parent Repo**: [https://github.com/ikhode/mql5](https://github.com/ikhode/mql5)
