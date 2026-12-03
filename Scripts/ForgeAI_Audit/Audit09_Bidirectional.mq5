//+------------------------------------------------------------------+
//| Audit09_Bidirectional.mq5 — Bidirectional Recurrent Layers       |
//| ForgeAI Deep Learning Framework v0.7.0                           |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Audit Suite"
#property version   "1.00"

#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

//--- Suma ponderada: el gradiente analitico corresponde a sum(g[k]*out[k]),
//    no a la suma plana de la salida. Necesario para comparar con dif. finitas.
double WeightedSum(const vector &v, const vector &g) {
   int n = (int)MathMin(v.Size(), g.Size());
   double s = 0.0;
   for(int i = 0; i < n; i++) s += v[i] * g[i];
   return s;
}

//+------------------------------------------------------------------+
//| A. Forma y sanidad numerica del forward bidireccional            |
//+------------------------------------------------------------------+
void RunBiLSTMForwardChecks() {
   AuditSection("A. BiLSTM Forward Shape & Finiteness");
   MathSrand(42);

   int T = 4, F = 2, H = 3;
   CBidirectionalLSTM bi(H, T, F, false, INIT_GLOROT_UNIFORM, "bilstm_fwd");
   bi.Build(T * F);

   AuditCheck("BiLSTM OutputSize == 2H", bi.OutputSize() == 2 * H,
              "got=" + IntegerToString(bi.OutputSize()));
   AuditCheck("BiLSTM InputSize == T*F", bi.InputSize() == T * F,
              "got=" + IntegerToString(bi.InputSize()));

   vector in_data; in_data.Init((ulong)(T * F));
   for(int i = 0; i < T * F; i++) in_data[i] = (double)(i + 1) * 0.1;

   vector out_data;
   bi.Forward(in_data, out_data, true);

   AuditCheck("BiLSTM forward shape 2H", out_data.Size() == (ulong)(2 * H),
              "size=" + IntegerToString((int)out_data.Size()));

   bool finite = true;
   for(int k = 0; k < (int)out_data.Size(); k++)
      if(!MathIsValidNumber(out_data[k])) finite = false;
   AuditCheck("BiLSTM forward output finite", finite);

   //--- Cableado de las dos direcciones: la salida debe ser exactamente
   //    [forward(in) | backward(in invertida)], sin mezclar mitades ni
   //    reordenar de mas. Cada direccion tiene pesos propios, asi que la
   //    referencia se calcula con las capas internas, no por simetria.
   CLSTMLayer *lf = dynamic_cast<CLSTMLayer *>(bi.ForwardLayer());
   CLSTMLayer *lb = dynamic_cast<CLSTMLayer *>(bi.BackwardLayer());
   if(lf == NULL || lb == NULL) { AuditCheck("BiLSTM exposes both directions", false); return; }

   vector rev_in; rev_in.Init((ulong)(T * F));
   for(int t = 0; t < T; t++)
      for(int j = 0; j < F; j++) rev_in[t * F + j] = in_data[(T - 1 - t) * F + j];

   vector ref_f, ref_b;
   lf.Forward(in_data, ref_f, false);
   lb.Forward(rev_in, ref_b, false);

   double wire_err = 0.0;
   for(int k = 0; k < H; k++) {
      wire_err = MathMax(wire_err, MathAbs(out_data[k] - ref_f[k]));
      wire_err = MathMax(wire_err, MathAbs(out_data[H + k] - ref_b[k]));
   }
   AuditCheck("BiLSTM output wires forward/backward halves", wire_err < 1e-12,
              "maxDiff=" + DoubleToString(wire_err, 14));
}

//+------------------------------------------------------------------+
//| B. Gradiente analitico vs diferencias finitas (BiLSTM)           |
//+------------------------------------------------------------------+
void RunBiLSTMGradientCheck() {
   AuditSection("B. BiLSTM Gradient Check vs Finite Differences");
   MathSrand(42);

   int T = 4, F = 2, H = 3;
   CBidirectionalLSTM bi(H, T, F, false, INIT_GLOROT_UNIFORM, "bilstm_grad");
   bi.Build(T * F);

   vector in_data; in_data.Init((ulong)(T * F));
   for(int i = 0; i < T * F; i++) in_data[i] = (double)(i + 1) * 0.1;

   vector out_data;
   bi.Forward(in_data, out_data, true);

   vector grad_out; grad_out.Init((ulong)(2 * H)); grad_out.Fill(1.0);

   bi.ZeroGrad();
   vector grad_in;
   bi.Backward(in_data, grad_out, grad_in);

   AuditCheck("BiLSTM grad_in shape T*F", grad_in.Size() == (ulong)(T * F),
              "size=" + IntegerToString((int)grad_in.Size()));

   CLSTMLayer *lf = dynamic_cast<CLSTMLayer *>(bi.ForwardLayer());
   CLSTMLayer *lb = dynamic_cast<CLSTMLayer *>(bi.BackwardLayer());
   AuditCheck("BiLSTM exposes both LSTM directions", lf != NULL && lb != NULL);
   if(lf == NULL || lb == NULL) return;

   double eps = 1e-6;

   //--- Direccion forward
   double orig_f = lf.m_W[0][0];
   lf.m_W[0][0] = orig_f + eps;
   vector out_fp; bi.Forward(in_data, out_fp, true);
   double loss_fp = out_fp.Sum();
   lf.m_W[0][0] = orig_f - eps;
   vector out_fm; bi.Forward(in_data, out_fm, true);
   double loss_fm = out_fm.Sum();
   lf.m_W[0][0] = orig_f;

   double num_f = (loss_fp - loss_fm) / (2.0 * eps);
   double ana_f = lf.m_dW[0][0];
   double rel_f = AuditRelErr(ana_f, num_f);
   AuditCheck("BiLSTM forward-direction dW relative error < 1e-4", rel_f < 1e-4,
              "ana=" + DoubleToString(ana_f, 8) + " num=" + DoubleToString(num_f, 8) +
              " relErr=" + DoubleToString(rel_f, 8));

   //--- Direccion backward
   double orig_b = lb.m_W[0][0];
   lb.m_W[0][0] = orig_b + eps;
   vector out_bp; bi.Forward(in_data, out_bp, true);
   double loss_bp = out_bp.Sum();
   lb.m_W[0][0] = orig_b - eps;
   vector out_bm; bi.Forward(in_data, out_bm, true);
   double loss_bm = out_bm.Sum();
   lb.m_W[0][0] = orig_b;

   double num_b = (loss_bp - loss_bm) / (2.0 * eps);
   double ana_b = lb.m_dW[0][0];
   double rel_b = AuditRelErr(ana_b, num_b);
   AuditCheck("BiLSTM backward-direction dW relative error < 1e-4", rel_b < 1e-4,
              "ana=" + DoubleToString(ana_b, 8) + " num=" + DoubleToString(num_b, 8) +
              " relErr=" + DoubleToString(rel_b, 8));

   //--- Gradiente respecto a la entrada: valida que la suma de las dos
   //    direcciones en grad_in sea correcta (no solo la de los pesos).
   double orig_x0 = in_data[0];
   in_data[0] = orig_x0 + eps;
   vector out_xp; bi.Forward(in_data, out_xp, true);
   double loss_xp = out_xp.Sum();
   in_data[0] = orig_x0 - eps;
   vector out_xm; bi.Forward(in_data, out_xm, true);
   double loss_xm = out_xm.Sum();
   in_data[0] = orig_x0;

   double num_x = (loss_xp - loss_xm) / (2.0 * eps);
   double rel_x = AuditRelErr(grad_in[0], num_x);
   AuditCheck("BiLSTM dInput relative error < 1e-4", rel_x < 1e-4,
              "ana=" + DoubleToString(grad_in[0], 8) + " num=" + DoubleToString(num_x, 8) +
              " relErr=" + DoubleToString(rel_x, 8));
}

//+------------------------------------------------------------------+
//| C. BiGRU: forma y gradientes de ambas direcciones                |
//+------------------------------------------------------------------+
void RunBiGRUChecks() {
   AuditSection("C. BiGRU Forward Shape & Gradient Check");
   MathSrand(42);

   int T = 4, F = 2, H = 3;
   CBidirectionalGRU bi(H, T, F, false, INIT_GLOROT_UNIFORM, "bigru_check");
   bi.Build(T * F);

   vector in_data; in_data.Init((ulong)(T * F));
   for(int i = 0; i < T * F; i++) in_data[i] = (double)(i + 1) * 0.1;

   vector out_data;
   bi.Forward(in_data, out_data, true);
   AuditCheck("BiGRU forward shape 2H", out_data.Size() == (ulong)(2 * H),
              "size=" + IntegerToString((int)out_data.Size()));

   bool finite = true;
   for(int k = 0; k < (int)out_data.Size(); k++)
      if(!MathIsValidNumber(out_data[k])) finite = false;
   AuditCheck("BiGRU forward output finite", finite);

   vector grad_out; grad_out.Init((ulong)(2 * H)); grad_out.Fill(1.0);
   bi.ZeroGrad();
   vector grad_in;
   bi.Backward(in_data, grad_out, grad_in);

   CGRULayer *lf = dynamic_cast<CGRULayer *>(bi.ForwardLayer());
   CGRULayer *lb = dynamic_cast<CGRULayer *>(bi.BackwardLayer());
   AuditCheck("BiGRU exposes both GRU directions", lf != NULL && lb != NULL);
   if(lf == NULL || lb == NULL) return;

   double eps = 1e-6;

   double orig_f = lf.m_W[0][0];
   lf.m_W[0][0] = orig_f + eps;
   vector out_fp; bi.Forward(in_data, out_fp, true);
   double loss_fp = out_fp.Sum();
   lf.m_W[0][0] = orig_f - eps;
   vector out_fm; bi.Forward(in_data, out_fm, true);
   double loss_fm = out_fm.Sum();
   lf.m_W[0][0] = orig_f;

   double num_f = (loss_fp - loss_fm) / (2.0 * eps);
   double rel_f = AuditRelErr(lf.m_dW[0][0], num_f);
   AuditCheck("BiGRU forward-direction dW relative error < 1e-4", rel_f < 1e-4,
              "ana=" + DoubleToString(lf.m_dW[0][0], 8) + " num=" + DoubleToString(num_f, 8) +
              " relErr=" + DoubleToString(rel_f, 8));

   double orig_b = lb.m_W[0][0];
   lb.m_W[0][0] = orig_b + eps;
   vector out_bp; bi.Forward(in_data, out_bp, true);
   double loss_bp = out_bp.Sum();
   lb.m_W[0][0] = orig_b - eps;
   vector out_bm; bi.Forward(in_data, out_bm, true);
   double loss_bm = out_bm.Sum();
   lb.m_W[0][0] = orig_b;

   double num_b = (loss_bp - loss_bm) / (2.0 * eps);
   double rel_b = AuditRelErr(lb.m_dW[0][0], num_b);
   AuditCheck("BiGRU backward-direction dW relative error < 1e-4", rel_b < 1e-4,
              "ana=" + DoubleToString(lb.m_dW[0][0], 8) + " num=" + DoubleToString(num_b, 8) +
              " relErr=" + DoubleToString(rel_b, 8));
}

//+------------------------------------------------------------------+
//| D. Modo returnSequences: forma (T, 2H) y BPTT sobre la secuencia |
//+------------------------------------------------------------------+
void RunReturnSequenceChecks() {
   AuditSection("D. BiLSTM returnSequences Shape & BPTT");
   MathSrand(7);

   int T = 5, F = 1, H = 3;
   CBidirectionalLSTM bi(H, T, F, true, INIT_GLOROT_UNIFORM, "bilstm_seq");
   bi.Build(T * F);

   AuditCheck("BiLSTM returnSeq OutputSize == T*2H", bi.OutputSize() == T * 2 * H,
              "got=" + IntegerToString(bi.OutputSize()));

   vector in_data; in_data.Init((ulong)(T * F));
   for(int i = 0; i < T * F; i++) in_data[i] = MathSin(0.3 * (i + 1));

   vector out_data;
   bi.Forward(in_data, out_data, true);
   AuditCheck("BiLSTM returnSeq forward shape T*2H", out_data.Size() == (ulong)(T * 2 * H),
              "size=" + IntegerToString((int)out_data.Size()));

   vector grad_out; grad_out.Init((ulong)(T * 2 * H));
   for(int i = 0; i < (int)grad_out.Size(); i++) grad_out[i] = (i % 3 == 0) ? 1.0 : -0.5;

   bi.ZeroGrad();
   vector grad_in;
   bi.Backward(in_data, grad_out, grad_in);

   bool finite = true;
   for(int j = 0; j < (int)grad_in.Size(); j++)
      if(!MathIsValidNumber(grad_in[j])) finite = false;
   AuditCheck("BiLSTM returnSeq grad_in finite", finite && grad_in.Size() == (ulong)(T * F),
              "size=" + IntegerToString((int)grad_in.Size()));

   CLSTMLayer *lf = dynamic_cast<CLSTMLayer *>(bi.ForwardLayer());
   if(lf == NULL) { AuditCheck("BiLSTM returnSeq exposes forward layer", false); return; }

   double eps = 1e-6;
   double orig = lf.m_W[1][0];
   lf.m_W[1][0] = orig + eps;
   vector out_p; bi.Forward(in_data, out_p, true);
   double loss_p = WeightedSum(out_p, grad_out);
   lf.m_W[1][0] = orig - eps;
   vector out_m; bi.Forward(in_data, out_m, true);
   double loss_m = WeightedSum(out_m, grad_out);
   lf.m_W[1][0] = orig;

   double num = (loss_p - loss_m) / (2.0 * eps);
   double rel = AuditRelErr(lf.m_dW[1][0], num);
   AuditCheck("BiLSTM returnSeq dW relative error < 1e-4", rel < 1e-4,
              "ana=" + DoubleToString(lf.m_dW[1][0], 8) + " num=" + DoubleToString(num, 8) +
              " relErr=" + DoubleToString(rel, 8));
}

//+------------------------------------------------------------------+
//| E. Aprendizaje end-to-end y persistencia binaria                 |
//+------------------------------------------------------------------+
void RunLearningAndPersistence() {
   AuditSection("E. BiLSTM Sine Wave Learning & Binary Persistence");
   MathSrand(12345);

   CSequential model;
   CBidirectionalLSTM *bi = new CBidirectionalLSTM(8, 5, 1, false, INIT_GLOROT_UNIFORM, "bilstm1");
   CDenseLayer *dense = new CDenseLayer(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "head");

   model.Add(bi);
   model.Add(dense);

   CAdam opt(0.01);
   CMSE loss;
   model.Compile(&opt, &loss, NULL);
   model.Build(5);

   matrix X(100, 5), Y(100, 1);
   for(int i = 0; i < 100; i++) {
      for(int t = 0; t < 5; t++) X[i][t] = MathSin(0.1 * (i + t));
      Y[i][0] = MathSin(0.1 * (i + 5));
   }

   double initial_loss = model.EvaluateLoss(X, Y);
   model.Fit(X, Y, 16, 50, 0.0);
   double final_loss = model.EvaluateLoss(X, Y);

   AuditCheck("BiLSTM model loss reduction > 50%", final_loss < initial_loss * 0.5,
              "init=" + DoubleToString(initial_loss, 6) + " final=" + DoubleToString(final_loss, 6));

   string fname = "Audit_BiLSTM_Model.bin";
   AuditCheck("BiLSTM SaveWeights binary", model.SaveWeights(fname));

   vector p1, p2;
   vector testX = X.Row(0);
   model.Predict(testX, p1);

   CSequential model2;
   CBidirectionalLSTM *bi2 = new CBidirectionalLSTM(8, 5, 1, false, INIT_GLOROT_UNIFORM, "bilstm1");
   CDenseLayer *dense2 = new CDenseLayer(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "head");
   model2.Add(bi2);
   model2.Add(dense2);
   model2.Build(5);

   AuditCheck("BiLSTM LoadWeights binary", model2.LoadWeights(fname));
   model2.Predict(testX, p2);

   double diff = MathAbs(p1[0] - p2[0]);
   AuditCheck("BiLSTM model binary persistence bit-exact", diff < 1e-12,
              "diff=" + DoubleToString(diff, 14));
}

void OnStart() {
   AuditBegin("Audit09_Bidirectional (BiLSTM & BiGRU)");

   RunBiLSTMForwardChecks();
   RunBiLSTMGradientCheck();
   RunBiGRUChecks();
   RunReturnSequenceChecks();
   RunLearningAndPersistence();

   AuditEnd();
}
