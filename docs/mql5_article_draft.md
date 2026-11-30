# ForgeAI: Un Framework de Deep Learning Nativo para MQL5

## Introducción

En el mundo del trading algorítmico moderno, la inteligencia artificial ya no es una opción, sino una necesidad. Sin embargo, la integración de modelos de Python (como PyTorch o TensorFlow) en MetaTrader 5 suele ser compleja, lenta y requiere dependencias externas que pueden fallar en entornos de ejecución real.

**ForgeAI** nace para resolver esto. Es un framework de Deep Learning de alto rendimiento escrito 100% en MQL5, diseñado para permitir a los traders construir, entrenar y desplegar redes neuronales complejas directamente dentro del terminal, sin necesidad de DLLs externas o llamadas a APIs lentas.

## Arquitectura de ForgeAI

ForgeAI sigue una arquitectura modular inspirada en Keras y PyTorch, facilitando la transición para aquellos que ya están familiarizados con la IA en otros lenguajes.

### Componentes Clave:
1. **Core Sequential Engine**: Permite apilar capas de forma sencilla.
2. **Capas (Layers)**: Soporte para capas densas (Dense), Activaciones (ReLU, Sigmoid, Tanh, Softmax) y capas de procesamiento de secuencias.
3. **Optimizadores**: Implementaciones de Adam y SGD optimizadas para matrices MQL5.
4. **Funciones de Pérdida**: MSE, Cross-Entropy y más.
5. **Persistencia**: Sistema de guardado y carga de modelos en formato binario para despliegue rápido.

## Ejemplo de Uso: Creando un Predictor de Tendencia

```cpp
#include <ForgeAI/ForgeAI.mqh>

// 1. Definir la arquitectura
CSequential *model = new CSequential();
model.Add(new CDenseLayer(64, "relu"));  // Capa de entrada con 64 neuronas
model.Add(new CDenseLayer(32, "relu"));  // Capa oculta
model.Add(new CDenseLayer(1, "sigmoid")); // Capa de salida (Compra/Venta)

// 2. Configurar el entrenamiento
model.Compile("adam", "mse");

// 3. Entrenar con datos del mercado
matrix inputs, targets;
// ... (Preparación de datos usando matrices MQL5)
model.Fit(inputs, targets, 100, 32); // 100 épocas, batch size 32

// 4. Realizar predicción
vector prediction = model.Predict(current_market_data);
```

## Por qué usar ForgeAI

1. **Latencia Cero**: Al ser código nativo, no hay retrasos en la comunicación entre procesos.
2. **Seguridad**: Tus modelos y estrategias no salen de tu terminal.
3. **Simplicidad**: API intuitiva que reduce el tiempo de desarrollo.
4. **Comunidad Abierta**: ForgeAI es open source, permitiendo que la comunidad cree y comparta nuevas capas y optimizadores.

## Únete a la Comunidad

Hemos lanzado un portal dedicado para la comunidad donde podrás encontrar:
- Documentación detallada.
- Ejemplos de Expert Advisors basados en ForgeAI.
- Foro de discusión y soporte.

**GitHub**: [ikhode/mql5-forgeai](https://github.com/ikhode/mql5)
**Documentación**: [https://forgeai.pages.dev](https://forgeai.pages.dev)

---

*Nota: Este framework está en constante evolución. Te invitamos a participar en el repositorio de GitHub enviando tus sugerencias y mejoras.*
