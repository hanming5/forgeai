//+------------------------------------------------------------------+
//| Audit05_Recurrent.mq5 — Recurrent Layers Audit (LSTM & GRU)      |
//| ForgeAI Deep Learning Framework v0.5.0                           |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Audit Suite"
#property version   "1.00"


#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

void RunLSTMGradientCheck() {
   AuditSection("A. LSTM Gradient Check vs Finite Differences");
   MathSrand(42);

   int T = 4, F = 2, H = 3;
   CLSTMLayer lstm(H, T, F, false, INIT_GLOROT_UNIFORM, "lstm_check");
   lstm.Build(T * F);

   vector in_data; in_data.Init((ulong)(T * F));
   for(int i = 0; i < T * F; i++) in_data[i] = (double)(i + 1) * 0.1;

   vector out_data;
   lstm.Forward(in_data, out_data, true);
   AuditCheck("LSTM Forward shape", out_data.Size() == (ulong)H, "H=" + IntegerToString(H));

   vector grad_out; grad_out.Init((ulong)H);
   for(int k = 0; k < H; k++) grad_out[k] = 1.0;

   vector grad_in;
   lstm.Backward(in_data, grad_out, grad_in);

   // Finite difference check on first weight element
   double eps = 1e-6;
   double orig_w = lstm.m_W[0][0];

   lstm.m_W[0][0] = orig_w + eps;
   vector out_plus; lstm.Forward(in_data, out_plus, true);
   double loss_plus = out_plus.Sum();

   lstm.m_W[0][0] = orig_w - eps;
   vector out_minus; lstm.Forward(in_data, out_minus, true);
   double loss_minus = out_minus.Sum();

   lstm.m_W[0][0] = orig_w; // Restore

   double num_grad = (loss_plus - loss_minus) / (2.0 * eps);
   double ana_grad = lstm.m_dW[0][0];

   double rel_err = AuditRelErr(ana_grad, num_grad);
   AuditCheck("LSTM dW relative error < 1e-4", rel_err < 1e-4,
              "ana=" + DoubleToString(ana_grad, 8) + " num=" + DoubleToString(num_grad, 8) + " relErr=" + DoubleToString(rel_err, 8));
}

void RunGRUGradientCheck() {
   AuditSection("B. GRU Gradient Check vs Finite Differences");
   MathSrand(42);

   int T = 4, F = 2, H = 3;
   CGRULayer gru(H, T, F, false, INIT_GLOROT_UNIFORM, "gru_check");
   gru.Build(T * F);

   vector in_data; in_data.Init((ulong)(T * F));
   for(int i = 0; i < T * F; i++) in_data[i] = (double)(i + 1) * 0.1;

   vector out_data;
   gru.Forward(in_data, out_data, true);
   AuditCheck("GRU Forward shape", out_data.Size() == (ulong)H, "H=" + IntegerToString(H));

   vector grad_out; grad_out.Init((ulong)H);
   for(int k = 0; k < H; k++) grad_out[k] = 1.0;

   vector grad_in;
   gru.Backward(in_data, grad_out, grad_in);

   double eps = 1e-6;
   double orig_w = gru.m_W[0][0];

   gru.m_W[0][0] = orig_w + eps;
   vector out_plus; gru.Forward(in_data, out_plus, true);
   double loss_plus = out_plus.Sum();

   gru.m_W[0][0] = orig_w - eps;
   vector out_minus; gru.Forward(in_data, out_minus, true);
   double loss_minus = out_minus.Sum();

   gru.m_W[0][0] = orig_w;

   double num_grad = (loss_plus - loss_minus) / (2.0 * eps);
   double ana_grad = gru.m_dW[0][0];

   double rel_err = AuditRelErr(ana_grad, num_grad);
   AuditCheck("GRU dW relative error < 1e-4", rel_err < 1e-4,
              "ana=" + DoubleToString(ana_grad, 8) + " num=" + DoubleToString(num_grad, 8) + " relErr=" + DoubleToString(rel_err, 8));
}

void RunSequenceLearningTest() {
   AuditSection("C. Sine Wave Sequence Prediction Learning");
   MathSrand(12345);

   CSequential model;
   CLSTMLayer *lstm = new CLSTMLayer(8, 5, 1, false, INIT_GLOROT_UNIFORM, "lstm1");
   CDenseLayer *dense = new CDenseLayer(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "head");

   model.Add(lstm);
   model.Add(dense);

   CAdam opt(0.01);
   CMSE loss;
   model.Compile(&opt, &loss, NULL);
   model.Build(5);

   // Generate sine wave dataset
   matrix X(100, 5), Y(100, 1);
   for(int i = 0; i < 100; i++) {
      for(int t = 0; t < 5; t++) {
         X[i][t] = MathSin(0.1 * (i + t));
      }
      Y[i][0] = MathSin(0.1 * (i + 5));
   }

   double initial_loss = model.EvaluateLoss(X, Y);
   model.Fit(X, Y, 16, 50, 0.0);
   double final_loss = model.EvaluateLoss(X, Y);

   AuditCheck("LSTM model loss reduction > 50%", final_loss < initial_loss * 0.5,
              "init=" + DoubleToString(initial_loss, 6) + " final=" + DoubleToString(final_loss, 6));

   // Persistence check
   string fname = "Audit_LSTM_Model.bin";
   AuditCheck("SaveWeights binary", model.SaveWeights(fname));

   vector p1, p2;
   vector testX = X.Row(0);
   model.Predict(testX, p1);

   // Reload weights into new model
   CSequential model2;
   CLSTMLayer *lstm2 = new CLSTMLayer(8, 5, 1, false, INIT_GLOROT_UNIFORM, "lstm1");
   CDenseLayer *dense2 = new CDenseLayer(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "head");
   model2.Add(lstm2); model2.Add(dense2);
   model2.Build(5);

   AuditCheck("LoadWeights binary", model2.LoadWeights(fname));
   model2.Predict(testX, p2);

   double diff = MathAbs(p1[0] - p2[0]);
   AuditCheck("LSTM model binary persistence bit-exact", diff < 1e-12, "diff=" + DoubleToString(diff, 14));
}

//+------------------------------------------------------------------+
//| D. GRU: la correccion del paso forward tambien cambia el          |
//|    entrenamiento, asi que se valida el aprendizaje end-to-end.    |
//+------------------------------------------------------------------+
void RunGRUSequenceLearningTest() {
   AuditSection("D. GRU Sine Wave Sequence Prediction Learning");
   MathSrand(12345);

   CSequential model;
   CGRULayer *gru = new CGRULayer(8, 5, 1, false, INIT_GLOROT_UNIFORM, "gru1");
   CDenseLayer *dense = new CDenseLayer(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "head");

   model.Add(gru);
   model.Add(dense);

   CAdam opt(0.01);
   CMSE loss;
   model.Compile(&opt, &loss, NULL);
   model.Build(5);

   matrix X(100, 5), Y(100, 1);
   for(int i = 0; i < 100; i++) {
      for(int t = 0; t < 5; t++) {
         X[i][t] = MathSin(0.1 * (i + t));
      }
      Y[i][0] = MathSin(0.1 * (i + 5));
   }

   double initial_loss = model.EvaluateLoss(X, Y);
   model.Fit(X, Y, 16, 50, 0.0);
   double final_loss = model.EvaluateLoss(X, Y);

   AuditCheck("GRU model loss reduction > 50%", final_loss < initial_loss * 0.5,
              "init=" + DoubleToString(initial_loss, 6) + " final=" + DoubleToString(final_loss, 6));
}

void OnStart() {
   AuditBegin("Audit05_Recurrent (LSTM & GRU)");

   RunLSTMGradientCheck();
   RunGRUGradientCheck();
   RunSequenceLearningTest();
   RunGRUSequenceLearningTest();

   AuditEnd();
}
