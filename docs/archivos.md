# Catálogo Oficial de Archivos de ForgeAI (v0.7.0)

Documentación exhaustiva de la estructura de archivos, módulos y clases reales que forman parte del framework de Deep Learning **ForgeAI** para MetaTrader 5 (MQL5).

Para consultar la versión principal en el directorio raíz de la librería, ver [archivos.md](../archivos.md).

---

## 📁 Directorio Raíz (`MQL5/Include/ForgeAI/`)

| Archivo | Descripción | Clases / Componentes Clave |
|---|---|---|
| `ForgeAI.mqh` | Inclusión maestra del framework | Carga todos los módulos (core, layers, models, optimizers, losses, metrics, callbacks, validation, utils, inference, feedback) |
| `README.md` | Guía principal del repositorio | Resumen del framework, tabla de componentes y resultados de auditoría v0.5.0 |
| `CHANGELOG.md` | Historial de versiones y cambios | Registro de actualizaciones de versiones 0.1.0 a 0.5.0 |
| `AUDIT_REPORT.md` | Informe detallado de verificación | Resultados de los 6 suites automáticos de auditoría (246/246 tests pasados) |
| `CONTRIBUTING.md` | Guía de contribución | Normas para desarrolladores |
| `LICENSE` | Licencia del proyecto | Licencia MIT |
| `archivos.md` | Catálogo de archivos y API real | Catálogo descriptivo |

---

## 🛠️ 1. Módulo Core (`core/`)

| Archivo | Descripción | Funcionalidades / Clases |
|---|---|---|
| `Activations.mqh` | Funciones de activación matriciales | `AF_NONE`, `AF_LINEAR`, `AF_RELU`, `AF_SIGMOID`, `AF_TANH`, `AF_LEAKY_RELU`, `AF_ELU`, `AF_SELU`, `AF_SWISH`, `AF_SOFTMAX` |
| `Initializers.mqh` | Inicialización de pesos | `INIT_GLOROT_UNIFORM`, `INIT_GLOROT_NORMAL`, `INIT_HE_UNIFORM`, `INIT_HE_NORMAL`, `INIT_XAVIER`, `INIT_ZERO`, `INIT_ONES`, `INIT_UNIFORM`, `INIT_GAUSSIAN` |
| `MathOps.mqh` | Operaciones matemáticas seguras | `ContainNonFinite`, `ClipVector`, `ClipMatrix`, derivadas numéricas |
| `MatrixOps.mqh` | Utilidades matriciales | Multiplicación, transposición y ajustes matriciales en MQL5 |
| `Tensor.mqh` | Envoltorio de tensores | Clase `CTensor` para soporte de dimensiones matriciales |
| `Serialization.mqh` | Persistencia binaria v2 | `SaveMatrixV2`, `LoadMatrixV2`, `SaveVectorV2`, `LoadVectorV2` |
| `SecureIO.mqh` | Persistencia binaria cifrada v3 | `SaveEncryptedModel`, `LoadEncryptedModel` con verificación HMAC |
| `AutoDiff.mqh` | Autodiferenciación basada en nodos | `CGraphNode`, `CVarNode`, `CAddNode`, `CMulNode` |

---

## 🧱 2. Módulo de Capas (`layers/`)

| Archivo | Clase Principal | Parámetros del Constructor / Descripción |
|---|---|---|
| `BaseLayer.mqh` | `CBaseLayer` | Clase base abstracta (`Forward`, `Backward`, `Build`, `Save`, `Load`, `OutputSize`, `Signature`) |
| `DenseLayer.mqh` | `CDenseLayer` | `CDenseLayer(int units, ENUM_ACTIVATION act=AF_RELU, ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="dense")` |
| `DropoutLayer.mqh` | `CDropoutLayer` | `CDropoutLayer(double rate=0.2, string name="dropout")` |
| `SoftmaxLayer.mqh` | `CSoftmaxLayer` | `CSoftmaxLayer(string name="softmax")` — Matriz Jacobiana exacta $dL/dz_i = y_i(g_i - \sum g_j y_j)$ |
| `LSTMLayer.mqh` | `CLSTMLayer` | `CLSTMLayer(int units, int timesteps=0, int features=0, bool returnSequences=false, ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="lstm")` — Recurrente con BPTT completo |
| `GRULayer.mqh` | `CGRULayer` | `CGRULayer(int units, int timesteps=0, int features=0, bool returnSequences=false, ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="gru")` — Recurrente con BPTT completo y puertas reset/update |
| `Conv1DLayer.mqh` | `CConv1DLayer`<br/>`CMaxPool1DLayer` | `CConv1DLayer(int filters, int kernelSize, int stride=1, bool samePadding=false, ENUM_ACTIVATION act=AF_RELU)`<br/>`CMaxPool1DLayer(int poolSize=2, int stride=0)` — Convolución y max pooling temporal 1D |

---

## 🏛️ 3. Módulo de Modelos (`models/`)

| Archivo | Clase Principal | Métodos Clave |
|---|---|---|
| `Sequential.mqh` | `CSequential` | `Add()`, `Compile()`, `Build()`, `Fit()`, `Predict()`, `EvaluateLoss()`, `EvaluateMetric()`, `SetTemporalSplit()`, `SaveToFile()`, `LoadFromFile()` |
| `Model.mqh` | `CModel` | Modelo Funcional DAG: `AddLayer()`, `SetInputNodes()`, `SetOutputNodes()`, `Compile()`, `Build()`, `Forward()`, `Backward()`, `SaveWeights()`, `LoadWeights()` |

---

## ⚡ 4. Módulo de Optimizadores (`optimizers/`)

| Archivo | Clase Principal | Parámetros del Constructor |
|---|---|---|
| `BaseOptimizer.mqh` | `CBaseOptimizer` | Clase base abstracta para optimizadores |
| `SGD.mqh` | `CSGD` | `CSGD(double lr=0.01, double momentum=0.0)` |
| `Adam.mqh` | `CAdam` | `CAdam(double lr=0.001, double beta1=0.9, double beta2=0.999, double epsilon=1e-8)` |
| `AdamW.mqh` | `CAdamW` | `CAdamW(double lr=0.001, double weightDecay=0.01, double beta1=0.9, double beta2=0.999, double epsilon=1e-8)` |
| `RMSProp.mqh` | `CRMSProp` | `CRMSProp(double lr=0.001, double rho=0.9, double epsilon=1e-8)` |

---

## 📉 5. Módulo de Funciones de Pérdida (`losses/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `BaseLoss.mqh` | `CBaseLoss` | Clase base abstracta de pérdida |
| `MSE.mqh` | `CMSE` | Mean Squared Error (Error Cuadrático Medio) |
| `MAE.mqh` | `CMAE` | Mean Absolute Error (Error Absoluto Medio) |
| `BinaryCrossEntropy.mqh` | `CBinaryCrossEntropy` | Entropía Cruzada Binaria para clasificación de 2 clases |
| `CategoricalCrossEntropy.mqh` | `CCategoricalCrossEntropy` | Entropía Cruzada Categórica para clasificación multiclase (BUY / SELL / HOLD) |

---

## 📊 6. Módulo de Métricas (`metrics/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `BaseMetric.mqh` | `CBaseMetric` | Clase base abstracta de métricas |
| `Accuracy.mqh` | `CAccuracy` | Precisión binaria con umbral 0.5 |
| `CategoricalAccuracy.mqh` | `CCategoricalAccuracy` | Precisión categórica basada en argmax |
| `RSquared.mqh` | `CRSquared` | Coeficiente de determinación R² para regresión |

---

## ⏱️ 7. Módulo de Callbacks (`callbacks/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `BaseCallback.mqh` | `CBaseCallback` | Clase base para callbacks de entrenamiento |
| `EarlyStopping.mqh` | `CEarlyStopping` | `CEarlyStopping(int patience=5, double minDelta=0.0001)` — Parada temprana por estancamiento |
| `ModelCheckpoint.mqh` | `CModelCheckpoint` | `CModelCheckpoint(string filepath, bool saveBestOnly=true)` — Guardado de los mejores pesos |

---

## 🚀 8. Inferencia Nativa (`inference/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `InferenceEngine.mqh` | `CInferenceEngine` | Motor congelado de alta velocidad para `OnTick()` (~1.8 µs por llamada). Métodos: `Freeze(CSequential *model)`, `PredictFastVector(const vector &x, vector &out)`, `PredictFastMatrix(const matrix &x, matrix &out)` |

---

## 🔄 9. Feedback & Aprendizaje Online (`feedback/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `ReplayBuffer.mqh` | `CReplayBuffer` | Búfer de experiencia estratificado para aprendizaje online y refuerzo |
| `AutoFeedback.mqh` | `CAutoFeedback` | Controlador de retroalimentación adaptativa para actualizar pesos tras el cierre de operaciones sin colapso del modelo |

---

## 🧰 10. Utilidades y Preprocesamiento (`utils/`)

| Archivo | Clases / Funciones | Descripción |
|---|---|---|
| `Normalizer.mqh` | `CMinMaxNormalizer`<br/>`CZScoreNormalizer`<br/>`COutOfSampleScaler` | Normalización MinMax, estandarización Z-Score y escalado fuera de muestra |
| `DataPipeline.mqh` | `CDataPipeline` | Procesamiento de datos y creación de ventanas de secuencias temporales `CreateWindows` |
| `DataUtils.mqh` | `CDataUtils` | `ShuffleIndices`, `TrainValSplit`, conversiones matriz/vector |
| `DatabaseManager.mqh` | `CDatabaseManager` | Integración con bases de datos SQLite nativas de MT5. Registra operaciones en `TradeMemory` (Ticket, Symbol, **Timeframe**, EntryConf, EntryPrice, Profit, ExitConf, Status) con migración idempotente para bases legacy y expone `GetAvgConfidence(symbol, timeframe, winners_only)` y `GetSymbolTimeframeStats(symbol, timeframe, ...)` |

---

## 🎯 11. Aprendizaje por Refuerzo (`rl/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `KNNQLearning.mqh` | `CKNNQLearning` | Q-Learning continuo no paramétrico: guarda prototipos de estado en memoria acotada (desalojo LRU / menor frecuencia) e interpola los Q-values de un estado nuevo a partir de sus `K` vecinos con kernel configurable (`KNN_KERNEL_INVERSE_DISTANCE`, `KNN_KERNEL_GAUSSIAN`, `KNN_KERNEL_UNIFORM`). Políticas `RL_POLICY_EPSILON_GREEDY`, `RL_POLICY_SOFTMAX` y `RL_POLICY_GREEDY`; actualización Bellman TD ponderada con umbral de novedad, decaimiento de epsilon y persistencia binaria `Save` / `Load` |

---

## 🔬 11. Validación y Selección de Atributos (`validation/`)

| Archivo | Clase Principal | Descripción |
|---|---|---|
| `PurgedCV.mqh` | `CPurgedKFold` | Validador cruzado con ventanas de purga y embargo para series temporales financieras (evita el sesgo de anticipación) |
| `FeatureImportance.mqh` | `CFeatureImportance` | Evaluación de importancia de atributos por permutación |

---

## 💡 Realidad Técnica del Framework (Sin Falsedades)

- **100% Nativo en MQL5**: No requiere instalaciones de Python, ni runtime ONNX, ni servidores DLL externos.
- **Sin Aceleración GPU / OpenCL**: La versión actual v0.5.0 ejecuta todo en CPU utilizando las funciones matriciales optimizadas de MetaTrader 5.
- **Enfoque en Series Temporales 1D**: No contiene capas de visión por computador 2D (Conv2D) ni Transformers/Attention. Soporta Densas, LSTM, GRU, Conv1D, MaxPool1D y grafos DAG.
