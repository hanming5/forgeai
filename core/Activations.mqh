#ifndef FORGEAI_ACTIVATIONS_MQH
#define FORGEAI_ACTIVATIONS_MQH
//+------------------------------------------------------------------+
//|  Activations.mqh — activation functions mapping for ForgeAI     |
//+------------------------------------------------------------------+

// Map original activation function names to MQL5 native equivalents
#define ACTIVATION_LINEAR      AF_LINEAR
#define ACTIVATION_RELU        AF_RELU
#define ACTIVATION_LEAKY_RELU  AF_LRELU
#define ACTIVATION_SIGMOID     AF_SIGMOID
#define ACTIVATION_TANH        AF_TANH
#define ACTIVATION_ELU         AF_ELU
#define ACTIVATION_SOFTMAX     AF_SOFTMAX

// Alias existing ENUM_ACTIVATION to MT5 native ENUM_ACTIVATION_FUNCTION
#define ENUM_ACTIVATION        ENUM_ACTIVATION_FUNCTION

#endif
