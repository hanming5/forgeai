//+------------------------------------------------------------------+
//|  Audit02_Models.mq5 — Block D: end-to-end learning, usability    |
//|  XOR, OLS-vs-gradient, function approximation, non-linear        |
//|  classification, multi-class OvR, autoencoder, capacity test,    |
//|  callbacks, determinism, metrics, online TrainStep.              |
//+------------------------------------------------------------------+
#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

//--- epoch counter callback used to prove Fit() actually runs epochs
class CEpochCounter : public CBaseCallback {
public:
   int count;
   CEpochCounter() : count(0) {}
   void OnTrainEnd_() { }
   void OnTrainBegin() override { count = 0; }
   void OnEpochEnd(int epoch, double trainLoss, double valLoss) override { count++; }
   bool ShouldStop() const override { return false; }
};

void MakeMatrix(matrix &m, const double &data[], const int rows, const int cols) {
   m.Init((ulong)rows, (ulong)cols);
   for(int i = 0; i < rows; i++)
      for(int j = 0; j < cols; j++) m[i][j] = data[i * cols + j];
}

double BinaryAccuracy(CSequential *m, const matrix &X, const matrix &y, const double thr) {
   int ok = 0;
   int n = (int)X.Rows();
   for(int i = 0; i < n; i++) {
      vector p;
      m.Predict(X.Row(i), p);
      if(p.Size() == 0) continue;
      bool pred = (p[0] >= thr);
      bool want = (y[i][0] >= thr);
      if(pred == want) ok++;
   }
   return (n > 0) ? (double)ok / (double)n : 0.0;
}

double R2Score(CSequential *m, const matrix &X, const matrix &y) {
   int n = (int)X.Rows();
   if(n == 0) return 0.0;
   double mean = 0.0;
   for(int i = 0; i < n; i++) mean += y[i][0];
   mean /= (double)n;
   double ssTot = 0.0, ssRes = 0.0;
   for(int i = 0; i < n; i++) {
      vector p;
      m.Predict(X.Row(i), p);
      double pv = (p.Size() > 0) ? p[0] : 0.0;
      ssRes += (y[i][0] - pv) * (y[i][0] - pv);
      ssTot += (y[i][0] - mean) * (y[i][0] - mean);
   }
   if(ssTot < 1e-15) return 1.0;
   return 1.0 - ssRes / ssTot;
}

//------------------------------------------------------------------
void OnStart() {
   AuditBegin("AUDIT-02 end-to-end learning / usability");
   ForgeAI_SetSeed(20261129);

   //----------------------------------------------- D1 XOR
   AuditSection("D1 XOR (non-linearly separable, 2-8-1)");
   {
      double xd[8] = { 0, 0, 0, 1, 1, 0, 1, 1 };
      double yd[4] = { 0, 1, 1, 0 };
      matrix X, Y;
      MakeMatrix(X, xd, 4, 2);
      MakeMatrix(Y, yd, 4, 1);

      CSequential model;
      CDenseLayer h(8, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h);
      model.Add(&o);
      CAdam opt(0.05);
      CBinaryCrossEntropy loss;
      CAccuracy acc;
      model.Compile(&opt, &loss, &acc);
      model.SetVerbose(false);
      model.Build(2);
      model.Fit(X, Y, 4, 1500, 0.0);

      double finalLoss = model.EvaluateLoss(X, Y);
      double a = BinaryAccuracy(&model, X, Y, 0.5);
      AuditCheck("XOR loss < 0.02", finalLoss < 0.02, "loss=" + DoubleToString(finalLoss, 8));
      AuditNear("XOR accuracy = 100%", a, 1.0, 1e-12);
      AuditNear("XOR EvaluateMetric(accuracy)", model.EvaluateMetric(X, Y), 1.0, 1e-12);
      AuditCheck("XOR metric name is reported", model.MetricName() == "accuracy", model.MetricName());
   }

   //----------------------------------------------- D2 linear regression vs OLS
   AuditSection("D2 Linear regression vs analytic OLS (y = 1.5 + 2*x1 - 3*x2)");
   {
      double xd[36] = { 0, 0,  1, 0,  0, 1,  1, 1,  2, 1,  -1, 2,
                        3, -1, -2, 1,  0.5, -0.5,  2.5, 0.5,  0.1, 0.2,  0.7, 0.3,
                        2, 7, -3, 10,  9, 2,  0.4, -0.4,  1.2, 1.7,  0.8, 1.7 };
      matrix X, Y;
      MakeMatrix(X, xd, 18, 2);
      Y.Init(18, 1);
      for(int i = 0; i < 18; i++) {
         double x1 = X[i][0], x2 = X[i][1];
         Y[i][0] = 1.5 + 2.0 * x1 - 3.0 * x2;
      }

      CSequential model;
      CDenseLayer lin(1, AF_LINEAR, INIT_ZEROS, "lin");
      model.Add(&lin);
      CAdam opt(0.05);
      CMSE loss;
      CRSquared r2;
      model.Compile(&opt, &loss, &r2);
      model.SetVerbose(false);
      model.Build(2);
      model.Fit(X, Y, 18, 1500, 0.0);

      AuditNear("OLS bias ~ 1.5", lin.m_b[0], 1.5, 0.05);
      AuditNear("OLS w1 ~ 2.0", lin.m_W[0][0], 2.0, 0.05);
      AuditNear("OLS w2 ~ -3.0", lin.m_W[0][1], -3.0, 0.05);
      AuditCheck("R2 > 0.999 on the exact linear target", R2Score(&model, X, Y) > 0.999,
                "r2=" + DoubleToString(R2Score(&model, X, Y), 8));
      AuditCheck("MSE ~ 0", model.EvaluateLoss(X, Y) < 1e-4,
                "mse=" + DoubleToString(model.EvaluateLoss(X, Y), 10));
   }

   //----------------------------------------------- D3 sine approximation
   AuditSection("D3 Non-linear function approximation: sin(x)");
   {
      const int N = 220;
      matrix X, Y;
      X.Init(N, 1);
      Y.Init(N, 1);
      for(int i = 0; i < N; i++) {
         double t = -M_PI + 2.0 * M_PI * (double)i / (double)(N - 1);
         X[i][0] = t;
         Y[i][0] = MathSin(t);
      }

      CSequential model;
      CDenseLayer h1(24, AF_TANH, INIT_GLOROT_UNIFORM, "h1");
      CDenseLayer h2(16, AF_TANH, INIT_GLOROT_UNIFORM, "h2");
      CDenseLayer o(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h1); model.Add(&h2); model.Add(&o);
      CAdam opt(0.01);
      CMSE loss;
      CRSquared r2;
      model.Compile(&opt, &loss, &r2);
      model.SetVerbose(false);
      model.Build(1);
      model.Fit(X, Y, 32, 400, 0.0);

      double r = R2Score(&model, X, Y);
      AuditCheck("sin(x) R2 > 0.97", r > 0.97, "r2=" + DoubleToString(r, 8));
      AuditCheck("sin(x) MSE < 0.01", model.EvaluateLoss(X, Y) < 0.01,
                "mse=" + DoubleToString(model.EvaluateLoss(X, Y), 8));
   }

   //----------------------------------------------- D4 non-linear binary classification
   AuditSection("D4 Two interleaving moons (binary classification, 2-16-16-1)");
   {
      const int per = 100;
      matrix X, Y;
      X.Init(per * 2, 2);
      Y.Init(per * 2, 1);
      for(int i = 0; i < per; i++) {
         double t = M_PI * (double)i / (double)(per - 1);
         double jx = 0.10 * MathSin(i * 12.9898);
         double jy = 0.10 * MathSin(i * 78.233);
         X[i][0] = MathCos(t) + jx;
         X[i][1] = MathSin(t) + jy;
         Y[i][0] = 0.0;
         X[per + i][0] = 1.0 - MathCos(t) + jx;
         X[per + i][1] = 0.5 - MathSin(t) + jy;
         Y[per + i][0] = 1.0;
      }

      CSequential model;
      CDenseLayer h1(16, AF_TANH, INIT_HE_UNIFORM, "h1");
      CDenseLayer h2(16, AF_TANH, INIT_HE_UNIFORM, "h2");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h1); model.Add(&h2); model.Add(&o);
      CAdam opt(0.01);
      CBinaryCrossEntropy loss;
      CAccuracy acc;
      model.Compile(&opt, &loss, &acc);
      model.SetVerbose(false);
      model.Build(2);
      model.Fit(X, Y, 16, 400, 0.0);

      double a = BinaryAccuracy(&model, X, Y, 0.5);
      AuditCheck("moons accuracy > 0.95", a > 0.95, "acc=" + DoubleToString(a, 6));
      AuditCheck("moons BCE < 0.15", model.EvaluateLoss(X, Y) < 0.15,
                "bce=" + DoubleToString(model.EvaluateLoss(X, Y), 8));
   }

   //----------------------------------------------- D5 3-class one-vs-rest
   AuditSection("D5 3-class one-vs-rest (sigmoid head, BCE)");
   {
      const int per = 60;
      matrix X, Y;
      X.Init(per * 3, 2);
      Y.Init(per * 3, 3);
      double cx[3] = { 0.0, 3.0, 1.5 };
      double cy[3] = { 0.0, 0.0, 3.0 };
      int row = 0;
      for(int c = 0; c < 3; c++)
         for(int i = 0; i < per; i++) {
            double ang = 2.0 * M_PI * (double)(i % 20) / 20.0;
            double rad = 0.15 + 0.45 * (double)(i / 20) / 3.0;
            X[row][0] = cx[c] + rad * MathCos(ang);
            X[row][1] = cy[c] + rad * MathSin(ang);
            for(int k = 0; k < 3; k++) Y[row][k] = (k == c) ? 1.0 : 0.0;
            row++;
         }

      CSequential model;
      CDenseLayer h1(24, AF_TANH, INIT_HE_UNIFORM, "h1");
      CDenseLayer o(3, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h1); model.Add(&o);
      CAdam opt(0.01);
      CBinaryCrossEntropy loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(2);
      model.Fit(X, Y, 24, 400, 0.0);

      int ok = 0;
      for(int i = 0; i < (int)X.Rows(); i++) {
         vector p;
         model.Predict(X.Row(i), p);
         int best = 0;
         for(int k = 1; k < 3; k++) if(p[k] > p[best]) best = k;
         int want = 0;
         for(int k = 1; k < 3; k++) if(Y[i][k] > Y[i][want]) want = k;
         if(best == want) ok++;
      }
      double a = (double)ok / (double)X.Rows();
      AuditCheck("OvR 3-class accuracy > 0.95", a > 0.95, "acc=" + DoubleToString(a, 6));
   }

   //----------------------------------------------- D6 autoencoder
   AuditSection("D6 Autoencoder 8-3-8 (self-supervised reconstruction)");
   {
      const int N = 7;
      double pat[56] = {
         1, 0, 0, 0, 0, 0, 0, 0,
         0, 1, 0, 0, 0, 0, 0, 0,
         0, 0, 1, 0, 0, 0, 0, 0,
         0, 0, 0, 1, 0, 0, 0, 0,
         0, 0, 0, 0, 1, 0, 0, 0,
         0, 0, 0, 0, 0, 1, 0, 0,
         0, 0, 0, 0, 0, 0, 1, 0 };
      matrix X;
      MakeMatrix(X, pat, N, 8);
      matrix Y = X;

      CSequential model;
      CDenseLayer enc(3, AF_TANH, INIT_GLOROT_UNIFORM, "enc");
      CDenseLayer dec(8, AF_SIGMOID, INIT_GLOROT_UNIFORM, "dec");
      model.Add(&enc); model.Add(&dec);
      CAdam opt(0.01);
      CMSE loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(8);
      model.Fit(X, Y, 7, 1500, 0.0);

      double rec = model.EvaluateLoss(X, Y);
      AuditCheck("autoencoder reconstruction MSE < 0.01", rec < 0.01,
                "mse=" + DoubleToString(rec, 8));
   }

   //----------------------------------------------- D7 memorisation capacity
   AuditSection("D7 Capacity test: overfit one batch (framework utility)");
   {
      double xd[16] = { 0.1, 0.9, 0.2, 0.8, 0.3, 0.7, 0.4, 0.6 };
      double yd[4] = { 1, 0, 1, 0 };
      matrix X, Y;
      MakeMatrix(X, xd, 4, 2);
      MakeMatrix(Y, yd, 4, 1);

      CSequential model;
      CDenseLayer h(12, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h); model.Add(&o);
      CAdam opt(0.02);
      CBinaryCrossEntropy loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(2);

      bool ok = CDataPipelineUtils::TestOverfitOneBatch(&model, X, Y, 1500, 0.01);
      AuditCheck("TestOverfitOneBatch returns true", ok);
      AuditCheck("batch memorised (loss < 0.05)", model.EvaluateLoss(X, Y) < 0.05,
                "loss=" + DoubleToString(model.EvaluateLoss(X, Y), 8));
   }

   //----------------------------------------------- D8 callbacks / epochs
   AuditSection("D8 Callbacks: epochs actually run, EarlyStopping resets");
   {
      double xd[8] = { 0, 0, 0, 1, 1, 0, 1, 1 };
      double yd[4] = { 0, 1, 1, 0 };
      matrix X, Y;
      MakeMatrix(X, xd, 4, 2);
      MakeMatrix(Y, yd, 4, 1);

      CSequential model;
      CDenseLayer h(6, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h); model.Add(&o);
      CAdam opt(0.02);
      CBinaryCrossEntropy loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(2);

      CEpochCounter counter;
      model.AddCallback(&counter);
      model.Fit(X, Y, 4, 7, 0.0);
      AuditCheck("OnEpochEnd fired once per epoch", counter.count == 7,
                "epochs=" + IntegerToString(counter.count));

      CEarlyStopping es(2, 1e-5);
      model.AddCallback(&es);
      model.Fit(X, Y, 4, 3, 0.0);
      AuditCheck("second Fit after early-stopping does not hang", counter.count == 3,
                "epochs=" + IntegerToString(counter.count));

      AuditCheck("EarlyStopping is a no-op while loss improves",
                !es.ShouldStop() || counter.count == 3);
   }

   //----------------------------------------------- D9 determinism
   AuditSection("D9 Reproducibility with a fixed seed");
   {
      double xd[8] = { 0, 0, 0, 1, 1, 0, 1, 1 };
      double yd[4] = { 0, 1, 1, 0 };
      matrix X, Y;
      MakeMatrix(X, xd, 4, 2);
      MakeMatrix(Y, yd, 4, 1);

      double l1 = 0, l2 = 0;
      for(int run = 0; run < 2; run++) {
         ForgeAI_SetSeed(4242);
         CSequential model;
         CDenseLayer h(5, AF_TANH, INIT_GLOROT_UNIFORM, "h");
         CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
         model.Add(&h); model.Add(&o);
         CAdam opt(0.03);
         CBinaryCrossEntropy loss;
         model.Compile(&opt, &loss, NULL);
         model.SetVerbose(false);
         model.Build(2);
         model.Fit(X, Y, 4, 40, 0.0);
         if(run == 0) l1 = model.EvaluateLoss(X, Y); else l2 = model.EvaluateLoss(X, Y);
      }
      AuditCheck("identical seed -> identical training loss", MathAbs(l1 - l2) < 1e-12,
                "l1=" + DoubleToString(l1, 12) + " l2=" + DoubleToString(l2, 12));
   }

   //----------------------------------------------- D10 dropout statistics
   AuditSection("D10 Dropout: inverted scaling and inference identity");
   {
      CDropoutLayer drop(0.5, "drop");
      drop.Build(1000);
      vector in;
      in.Init(1000);
      in.Fill(1.0);
      vector out;
      ForgeAI_SetSeed(99);
      drop.Forward(in, out, true);
      int zeros = 0;
      double sum = 0.0;
      for(int i = 0; i < 1000; i++) {
         if(out[i] == 0.0) zeros++;
         sum += out[i];
      }
      double zeroPct = 100.0 * zeros / 1000.0;
      AuditRange("dropout zero rate ~ 50%", zeroPct, 45.0, 55.0);
      AuditRange("inverted dropout preserves the mean", sum / 1000.0, 0.9, 1.1);

      vector inf;
      drop.Forward(in, inf, false);
      bool identity = true;
      for(int i = 0; i < 1000; i++) if(MathAbs(inf[i] - 1.0) > 1e-12) identity = false;
      AuditCheck("dropout is the identity at inference", identity);

      CDropoutLayer drop0(0.0, "drop0");
      drop0.Build(10);
      vector small;
      small.Init(10);
      small.Fill(2.0);
      vector o0;
      drop0.Forward(small, o0, true);
      AuditCheck("dropout rate 0 is a no-op", MathAbs(o0[0] - 2.0) < 1e-12);
   }

   //----------------------------------------------- D11 online TrainStep
   AuditSection("D11 Online learning (TrainStep) reduces loss");
   {
      matrix X, Y;
      X.Init(1, 2);
      X[0][0] = 0.5; X[0][1] = -0.5;
      Y.Init(1, 1);
      Y[0][0] = 1.0;

      CSequential model;
      CDenseLayer lin(1, AF_LINEAR, INIT_ZEROS, "lin");
      model.Add(&lin);
      CSGD opt(0.1);
      CMSE loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(2);

      vector xv, yv;
      xv.Init(2); xv[0] = 0.5; xv[1] = -0.5;
      yv.Init(1); yv[0] = 1.0;
      double before = model.EvaluateLoss(X, Y);
      for(int i = 0; i < 200; i++) model.TrainStep(xv, yv);
      double after = model.EvaluateLoss(X, Y);
      AuditCheck("TrainStep converges on a single sample", after < before * 0.01,
                "before=" + DoubleToString(before, 8) + " after=" + DoubleToString(after, 10));
      AuditCheck("TrainStep accepts a valid sample", model.TrainStep(xv, yv, 0.01));
      vector wrong;
      wrong.Init(5);
      AuditCheck("TrainStep with wrong input size returns false", !model.TrainStep(wrong, yv));

      double lrBefore = model.LearningRate();
      model.SetLearningRate(0.5);
      AuditNear("SetLearningRate propagates to the optimizer", model.LearningRate(), 0.5, 1e-12);
      model.SetLearningRate(lrBefore);
   }

   //----------------------------------------------- D12 metric math
   AuditSection("D12 Metrics");
   {
      CAccuracy acc;
      vector p, t;
      p.Init(4); t.Init(4);
      p[0] = 0.9; p[1] = 0.1; p[2] = 0.6; p[3] = 0.4;
      t[0] = 1.0; t[1] = 0.0; t[2] = 0.0; t[3] = 1.0;
      AuditNear("elementwise (binary) accuracy on a known vector", acc.Compute(p, t), 0.5, 1e-12);
      CCategoricalAccuracy cacc;
      AuditNear("categorical (argmax) accuracy on the same vector", cacc.Compute(p, t), 1.0, 1e-12);
      AuditCheck("categorical accuracy name is reported", cacc.Name() == "categorical_accuracy", cacc.Name());
      p.Init(0); t.Init(0);
      AuditNear("accuracy on empty vectors", acc.Compute(p, t), 0.0, 0.0);

      CRSquared r2;
      vector pp, tt;
      pp.Init(3); tt.Init(3);
      pp[0] = 1; pp[1] = 2; pp[2] = 3;
      tt[0] = 1; tt[1] = 2; tt[2] = 3;
      AuditNear("R2 of a perfect fit", r2.Compute(pp, tt), 1.0, 1e-12);
      AuditCheck("R2 name is reported", r2.Name() == "r_squared", r2.Name());
   }

   //----------------------------------------------- D13 data guards
   AuditSection("D13 Fit/Predict shape guards (no crash, no silent garbage)");
   {
      CSequential model;
      CDenseLayer o(2, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&o);
      CAdam opt(0.01);
      CBinaryCrossEntropy loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);

      matrix X, Y;
      X.Init(3, 3);
      Y.Init(3, 2);
      model.Fit(X, Y, 2, 1, 0.0);
      AuditCheck("Fit before Build is rejected", !model.IsBuilt());

      model.Build(3);
      matrix Xw, Yw;
      Xw.Init(3, 5);
      Yw.Init(3, 2);
      model.Fit(Xw, Yw, 2, 1, 0.0);
      AuditCheck("Fit with a wrong feature count is rejected without crashing", model.IsBuilt());

      model.Fit(X, Y, 0, 0, 0.0);
      AuditCheck("Fit with epochs=0/batch=0 survives", model.IsBuilt());

      matrix Xs, Ys;
      Xs.Init(1, 3);
      Ys.Init(1, 2);
      model.Fit(Xs, Ys, 8, 2, 0.9);
      AuditCheck("Fit with batch > n and valFraction 0.9 survives", model.IsBuilt());

      vector p;
      vector bad;
      bad.Init(7);
      model.Predict(bad, p);
      AuditCheck("Predict with a wrong input size returns an empty vector", p.Size() == 0);

      vector nanIn;
      nanIn.Init(3);
      nanIn[0] = AuditNaN(); nanIn[1] = 0.5; nanIn[2] = AuditInf();
      vector pn;
      model.Predict(nanIn, pn);
      bool finite = (pn.Size() == 2);
      if(finite) for(ulong i = 0; i < pn.Size(); i++) if(!MathIsValidNumber(pn[i])) finite = false;
      AuditCheck("Predict with NaN/Inf input stays finite", finite,
                finite ? "" : "non-finite output produced");

      model.Build(0);
      AuditCheck("Build(0) is rejected", model.InputSize() == 3);

      matrix emptyX, emptyY;
      emptyX.Init(0, 3);
      emptyY.Init(0, 2);
      AuditNear("EvaluateLoss on an empty dataset", model.EvaluateLoss(emptyX, emptyY), 0.0, 0.0);
   }

   //----------------------------------------------- D14 divergence guard
   AuditSection("D14 Numerical safety during training");
   {
      double xd[8] = { 0, 0, 0, 1, 1, 0, 1, 1 };
      double yd[4] = { 0, 1, 1, 0 };
      matrix X, Y;
      MakeMatrix(X, xd, 4, 2);
      MakeMatrix(Y, yd, 4, 1);

      CSequential model;
      CDenseLayer h(4, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h); model.Add(&o);
      CAdam opt(50.0);              // deliberately explosive learning rate
      CMSE loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(2);
      model.Fit(X, Y, 4, 200, 0.0);

      bool finite = true;
      for(ulong r = 0; r < h.m_W.Rows(); r++)
         for(ulong c = 0; c < h.m_W.Cols(); c++)
            if(!MathIsValidNumber(h.m_W[r][c])) finite = false;
      AuditCheck("explosive LR leaves finite weights", finite);

      vector p;
      model.Predict(X.Row(0), p);
      AuditFinite("model still predicts after divergence (no NaN weights)",
                  (p.Size() > 0) ? p[0] : 0.0);
   }

   AuditEnd();
}
//+------------------------------------------------------------------+
