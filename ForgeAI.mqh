//+------------------------------------------------------------------+
//|                                                       ForgeAI.mqh |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//|                          https://github.com/ikhode/forgeai           |
//|                                          License: MIT             |
//+------------------------------------------------------------------+
#ifndef FORGEAI_MAIN_MQH
#define FORGEAI_MAIN_MQH
// 0.6.0 — Layer Normalization (CLayerNorm), 1D Self-Attention (CAttentionLayer),
//         Learning Rate Schedulers (CCosineAnnealingLR, CReduceLROnPlateau, CStepLR),
//         Gradient Clipping (CLIP_BY_VALUE, CLIP_BY_NORM), Class Weighting in CCategoricalCrossEntropy.
// 0.5.0 — Recurrent (CLSTMLayer, CGRULayer with BPTT), Conv1D (CConv1DLayer, CMaxPool1DLayer),
//         Functional API (CModel DAG network), Multi-Class Trading EA.

//--- Core & Math Stability
#include "core/Tensor.mqh"
#include "core/MatrixOps.mqh"
#include "core/MathOps.mqh"
#include "core/Activations.mqh"
#include "core/Initializers.mqh"
#include "core/Serialization.mqh"
#include "core/AutoDiff.mqh"

//--- Layers
#include "layers/BaseLayer.mqh"
#include "layers/DenseLayer.mqh"
#include "layers/DropoutLayer.mqh"
#include "layers/SoftmaxLayer.mqh"
#include "layers/LSTMLayer.mqh"
#include "layers/GRULayer.mqh"
#include "layers/Conv1DLayer.mqh"
#include "layers/LayerNorm.mqh"
#include "layers/AttentionLayer.mqh"
#include "layers/Bidirectional.mqh"

//--- Models
#include "models/Sequential.mqh"
#include "models/Model.mqh"

//--- Optimizers
#include "optimizers/BaseOptimizer.mqh"
#include "optimizers/SGD.mqh"
#include "optimizers/Adam.mqh"
#include "optimizers/AdamW.mqh"
#include "optimizers/RMSProp.mqh"
#include "optimizers/Schedulers.mqh"

//--- Losses
#include "losses/BaseLoss.mqh"
#include "losses/MSE.mqh"
#include "losses/MAE.mqh"
#include "losses/BinaryCrossEntropy.mqh"
#include "losses/CategoricalCrossEntropy.mqh"

//--- Metrics
#include "metrics/BaseMetric.mqh"
#include "metrics/Accuracy.mqh"
#include "metrics/CategoricalAccuracy.mqh"
#include "metrics/RSquared.mqh"
#include "metrics/FinancialMetrics.mqh"

//--- Callbacks
#include "callbacks/BaseCallback.mqh"
#include "callbacks/EarlyStopping.mqh"
#include "callbacks/ModelCheckpoint.mqh"

//--- Validation & Pipeline
#include "validation/PurgedCV.mqh"
#include "validation/FeatureImportance.mqh"
#include "validation/WalkForwardEngine.mqh"
#include "utils/DataUtils.mqh"
#include "utils/Normalizer.mqh"
#include "utils/DataPipeline.mqh"
#include "utils/DatabaseManager.mqh"

//--- Inferencia Ultra-Rapida
#include "inference/InferenceEngine.mqh"

//--- Feedback & Online Learning Anti-Collapse
#include "feedback/ReplayBuffer.mqh"
#include "feedback/AutoFeedback.mqh"
#include "feedback/ChampionChallenger.mqh"

//--- Reinforcement Learning & Non-Parametric Continuous Q-Learning
#include "rl/KNNQLearning.mqh"

#endif
