//+------------------------------------------------------------------+
//|                                              Bench_Inference.mq5 |
//|                     ForgeAI Inference & Latency Benchmark Suite |
//|                          https://github.com/ikhode/forgeai           |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Contributors"
#property link      "https://github.com/ikhode/forgeai"
#property version   "1.00"

#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

input int InpIterations = 10000; // Benchmark Iterations Per Architecture

//+------------------------------------------------------------------+
//| Measure Network Inference Latency                                |
//+------------------------------------------------------------------+
void BenchmarkArchitecture(const string name, CSequential *model, const int inputDim, const int iterations)
{
   AuditSection("Benchmark: " + name);

   if(model == NULL) {
      AuditCheck(name + " Initialization", false, "Model is NULL");
      return;
   }

   // 1. Build and Freeze into InferenceEngine
   model.Build(inputDim);
   CInferenceEngine engine;
   if(!engine.Freeze(model)) {
      AuditCheck(name + " Engine Freeze", false, "Failed to freeze model engine");
      return;
   }

   // 2. Prepare test input vector
   vector inputVec;
   inputVec.Init((ulong)inputDim);
   for(int i = 0; i < inputDim; i++) {
      inputVec[i] = (i % 2 == 0) ? 0.5 : -0.25;
   }

   vector outputVec;
   outputVec.Init(0);

   // Warm-up pass
   for(int w = 0; w < 100; w++) {
      engine.PredictFastVector(inputVec, outputVec);
   }

   // Benchmark pass
   ulong startMicros = GetMicrosecondCount();
   for(int k = 0; k < iterations; k++) {
      engine.PredictFastVector(inputVec, outputVec);
   }
   ulong elapsedMicros = GetMicrosecondCount() - startMicros;

   double totalMs = (double)elapsedMicros / 1000.0;
   double meanMicros = (double)elapsedMicros / (double)iterations;
   double opsPerSec = (double)iterations / ((double)elapsedMicros / 1000000.0);

   AuditInfo(StringFormat("%s: %d calls in %.2f ms | Mean Latency: %.3f us/call | Throughput: %.0f preds/sec",
                          name, iterations, totalMs, meanMicros, opsPerSec));

   AuditCheck(name + " Inference Validity", outputVec.Size() > 0 && MathIsValidNumber(outputVec[0]));
   AuditCheck(name + " Latency Bounds (< 100 us/call)", meanMicros < 100.0, StringFormat("Mean = %.3f us", meanMicros));
}

//+------------------------------------------------------------------+
//| Main Script Execution                                            |
//+------------------------------------------------------------------+
void OnStart()
{
   AuditBegin("Bench_Inference v0.7.0");

   // Entorno medido: sin esto las cifras no son reproducibles
   AuditInfo(StringFormat("Environment: %s build %d | x64 | %d CPU cores | RAM %d MB | OpenCL %s",
                          TerminalInfoString(TERMINAL_NAME),
                          (int)TerminalInfoInteger(TERMINAL_BUILD),
                          (int)TerminalInfoInteger(TERMINAL_CPU_CORES),
                          (int)TerminalInfoInteger(TERMINAL_MEMORY_PHYSICAL),
                          (TerminalInfoInteger(TERMINAL_OPENCL_SUPPORT) > 0) ? "yes" : "no"));

   //--- 1. Dense MLP (20-64-32-3)
   {
      CSequential *model = new CSequential();
      model.Add(new CDenseLayer(64, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(32, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("Dense MLP (20-64-32-3)", model, 20, InpIterations);
      delete model;
   }

   //--- 2. LSTM Recurrent Network (10 steps x 4 feats -> 16 units -> 3)
   {
      CSequential *model = new CSequential();
      model.Add(new CLSTMLayer(16, 10, 4, false, INIT_GLOROT_UNIFORM, "lstm"));
      model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("LSTM Recurrent (10x4 -> 16 -> 3)", model, 40, InpIterations);
      delete model;
   }

   //--- 3. GRU Recurrent Network (10 steps x 4 feats -> 16 units -> 3)
   {
      CSequential *model = new CSequential();
      model.Add(new CGRULayer(16, 10, 4, false, INIT_GLOROT_UNIFORM, "gru"));
      model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("GRU Recurrent (10x4 -> 16 -> 3)", model, 40, InpIterations);
      delete model;
   }

   //--- 4. Conv1D Sequence Extractor (10 steps x 4 feats -> 8 filters -> 3)
   {
      CSequential *model = new CSequential();
      model.Add(new CConv1DLayer(8, 3, 1, false, AF_RELU));
      model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("Conv1D Sequence (10x4 -> Conv1D -> 3)", model, 40, InpIterations);
      delete model;
   }

   //--- 5. LayerNorm + 1D Self-Attention Architecture
   {
      CSequential *model = new CSequential();
      model.Add(new CLayerNorm(1e-5, "norm"));
      model.Add(new CAttentionLayer("attn"));
      model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("LayerNorm + Self-Attention (10x4 -> Attn -> 3)", model, 40, InpIterations);
      delete model;
   }

   //--- 5b. Bidirectional LSTM (10 steps x 4 feats -> 16 units x 2 -> 3)
   {
      CSequential *model = new CSequential();
      model.Add(new CBidirectionalLSTM(16, 10, 4, false, INIT_GLOROT_UNIFORM, "bilstm"));
      model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("BiLSTM (10x4 -> 2x16 -> 3)", model, 40, InpIterations);
      delete model;
   }

   //--- 5c. Bidirectional GRU (10 steps x 4 feats -> 16 units x 2 -> 3)
   {
      CSequential *model = new CSequential();
      model.Add(new CBidirectionalGRU(16, 10, 4, false, INIT_GLOROT_UNIFORM, "bigru"));
      model.Add(new CDenseLayer(16, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Add(new CSoftmaxLayer());
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());

      BenchmarkArchitecture("BiGRU (10x4 -> 2x16 -> 3)", model, 40, InpIterations);
      delete model;
   }

   //--- 6. Training throughput (mismo MLP, lote realista de 2000 muestras)
   {
      CSequential *model = new CSequential();
      model.Add(new CDenseLayer(64, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(32, AF_RELU, INIT_GLOROT_UNIFORM));
      model.Add(new CDenseLayer(3, AF_LINEAR, INIT_GLOROT_UNIFORM));
      model.Compile(new CAdam(0.005), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());
      model.Build(20);

      int n = 2000;
      matrix X(n, 20), Y(n, 3);
      MathSrand(7);
      for(int i = 0; i < n; i++) {
         int label = i % 3;
         for(int j = 0; j < 20; j++) X[i][j] = (double)MathRand() / 32768.0 * 2.0 - 1.0;
         for(int c = 0; c < 3; c++) Y[i][c] = (c == label) ? 1.0 : 0.0;
      }

      ulong t0 = GetMicrosecondCount();
      model.Fit(X, Y, 32, 3, 0.2);
      ulong t1 = GetMicrosecondCount();

      double trainMs = (double)(t1 - t0) / 1000.0;
      double trainSamplesPerSec = (trainMs > 0.0) ? (double)(n * 3) / (trainMs / 1000.0) : 0.0;

      AuditInfo(StringFormat("Training (Dense 20-64-32-3): 3 epochs x %d samples in %.1f ms (%.0f samples/sec)",
                             n, trainMs, trainSamplesPerSec));
      AuditCheck("Training throughput measured", trainMs > 0.0 && MathIsValidNumber(trainSamplesPerSec),
                 StringFormat("%.1f ms", trainMs));
      delete model;
   }

   AuditEnd();
}
//+------------------------------------------------------------------+
