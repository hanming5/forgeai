//+------------------------------------------------------------------+
//|  Audit03_Prod.mq5 — persistence, inference, data pipeline,        |
//|  validation, multiclass fix, NaN guard, temporal split and        |
//|  performance benchmark.                                           |
//+------------------------------------------------------------------+
#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

class CValCapture : public CBaseCallback {
public:
   double lastVal;
   int    epochs;
   CValCapture() : lastVal(-1.0), epochs(0) {}
   void OnTrainBegin() override { epochs = 0; }
   void OnEpochEnd(int epoch, double trainLoss, double valLoss) override { lastVal = valLoss; epochs++; }
   bool ShouldStop() const override { return false; }
};

void MakeMatrix3(matrix &m, const double &data[], const int rows, const int cols) {
   m.Init((ulong)rows, (ulong)cols);
   for(int i = 0; i < rows; i++)
      for(int j = 0; j < cols; j++) m[i][j] = data[i * cols + j];
}

void BuildSmallModel(CSequential &m, CDenseLayer &h, CDenseLayer &o,
                     CAdam &opt, CBinaryCrossEntropy &loss, matrix &X, matrix &Y) {
   m.Add(&h); m.Add(&o);
   m.Compile(&opt, &loss, NULL);
   m.SetVerbose(false);
   m.Build((int)X.Cols());
   m.Fit(X, Y, 4, 300, 0.0);
}

//------------------------------------------------------------------
void OnStart() {
   AuditBegin("AUDIT-03 persistence / inference / pipeline / performance");
   ForgeAI_SetSeed(7777);

   double xd[8] = { 0, 0, 0, 1, 1, 0, 1, 1 };
   double yd[4] = { 0, 1, 1, 0 };
   matrix X, Y;
   MakeMatrix3(X, xd, 4, 2);
   MakeMatrix3(Y, yd, 4, 1);

   //----------------------------------------------- E1 binary persistence
   AuditSection("E1 SaveWeights / LoadWeights round trip");
   {
      CSequential model;
      CDenseLayer h(6, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt(0.05);
      CBinaryCrossEntropy loss;
      BuildSmallModel(model, h, o, opt, loss, X, Y);

      double ref[4];
      for(int i = 0; i < 4; i++) ref[i] = model.Predict(X.Row(i));
      bool saved = model.SaveWeights("ForgeAI_Audit_Model.bin", true);
      AuditCheck("SaveWeights returns true", saved);

      // Se destruye el modelo entrenado: se entrena mas para cambiar los pesos
      model.Fit(X, Y, 4, 200, 0.0);
      bool changed = MathAbs(model.Predict(X.Row(0)) - ref[0]) > 1e-9;
      AuditCheck("further training changes the predictions", changed);

      bool loaded = model.LoadWeights("ForgeAI_Audit_Model.bin");
      AuditCheck("LoadWeights returns true", loaded);
      double worst = 0.0;
      for(int i = 0; i < 4; i++) worst = MathMax(worst, MathAbs(model.Predict(X.Row(i)) - ref[i]));
      AuditNear("predictions restored bit-exactly", worst, 0.0, 0.0);

      // Optimizer state (Adam t) restored: un paso de entrenamiento tras cargar
      // no debe explotar por correccion de sesgo con t reiniciado a 1.
      double before = model.EvaluateLoss(X, Y);
      model.Fit(X, Y, 4, 1, 0.0);
      double after = model.EvaluateLoss(X, Y);
      AuditFinite("training continues after load", after);
      AuditCheck("one epoch after load does not destroy the loss", after <= before * 1.5,
                "before=" + DoubleToString(before, 8) + " after=" + DoubleToString(after, 8));
   }

   //----------------------------------------------- E2 architecture mismatch
   AuditSection("E2 Architecture / corruption guards");
   {
      CSequential other;
      CDenseLayer h(9, AF_TANH, INIT_GLOROT_UNIFORM, "h");   // 9 units instead of 6
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt(0.01);
      CBinaryCrossEntropy loss;
      other.Add(&h); other.Add(&o);
      other.Compile(&opt, &loss, NULL);
      other.SetVerbose(false);
      other.Build(2);
      vector beforeP;
      other.Predict(X.Row(2), beforeP);

      bool ok = other.LoadWeights("ForgeAI_Audit_Model.bin");
      AuditCheck("load with a different architecture is refused", !ok);
      vector afterP;
      other.Predict(X.Row(2), afterP);
      AuditNear("refused load leaves the model untouched", afterP[0] - beforeP[0], 0.0, 0.0);

      // Archivo inexistente
      CSequential none;
      CDenseLayer h2(6, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o2(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt2(0.01);
      none.Add(&h2); none.Add(&o2);
      none.Compile(&opt2, &loss, NULL);
      none.SetVerbose(false);
      none.Build(2);
      AuditCheck("missing file returns false", !none.LoadWeights("ForgeAI_NoSuchFile.bin"));

      // Archivo truncado / corrupto
      int fh = FileOpen("ForgeAI_Audit_Corrupt.bin", FILE_WRITE | FILE_BIN);
      if(fh != INVALID_HANDLE) {
         FileWriteInteger(fh, FORGEAI_FILE_MAGIC);
         FileWriteInteger(fh, FORGEAI_FILE_VERSION);
         FileWriteInteger(fh, 10);
         FileWriteString(fh, "basura");
         FileClose(fh);
      }
      bool corrupt = none.LoadWeights("ForgeAI_Audit_Corrupt.bin");
      AuditCheck("corrupt file is rejected", !corrupt);
      AuditCheck("model still usable after a corrupt load", none.IsBuilt());
      FileDelete("ForgeAI_Audit_Corrupt.bin");
   }

   //----------------------------------------------- E3 secure persistence
   AuditSection("E3 Encrypted persistence (SaveWeightsSecure)");
   {
      CSequential model;
      CDenseLayer h(6, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt(0.05);
      CBinaryCrossEntropy loss;
      BuildSmallModel(model, h, o, opt, loss, X, Y);

      double ref = model.Predict(X.Row(1));
      bool saved = model.SaveWeightsSecure("ForgeAI_Audit_Secure.bin", "s3cr3t-2026", "MODEL1", true);
      AuditCheck("SaveWeightsSecure returns true", saved);

      // El archivo no debe empezar por la firma en claro
      int fh = FileOpen("ForgeAI_Audit_Secure.bin", FILE_READ | FILE_BIN);
      bool headerHidden = true;
      if(fh != INVALID_HANDLE) {
         int first = FileReadInteger(fh);
         FileClose(fh);
         headerHidden = (first != FORGEAI_FILE_MAGIC3 && first != FORGEAI_FILE_MAGIC);
      }
      AuditCheck("encrypted file has no plain-text header", headerHidden);

      model.Fit(X, Y, 4, 100, 0.0);
      AuditCheck("wrong secret is rejected",
                 !model.LoadWeightsSecure("ForgeAI_Audit_Secure.bin", "wrong-secret", "MODEL1"));
      AuditCheck("wrong label is rejected",
                 !model.LoadWeightsSecure("ForgeAI_Audit_Secure.bin", "s3cr3t-2026", "MODEL2"));
      AuditCheck("right secret + label load the model",
                 model.LoadWeightsSecure("ForgeAI_Audit_Secure.bin", "s3cr3t-2026", "MODEL1"));
      AuditNear("encrypted round trip is exact", model.Predict(X.Row(1)), ref, 1e-12);

      // Manipulacion: se altera un byte del cuerpo
      int rh = FileOpen("ForgeAI_Audit_Secure.bin", FILE_READ | FILE_BIN);
      uchar raw[];
      if(rh != INVALID_HANDLE) {
         int n = (int)FileReadArray(rh, raw, 0, (int)FileSize(rh));
         FileClose(rh);
         if(n > 40) raw[n / 2] = (uchar)(raw[n / 2] ^ 0xFF);
      }
      int wh = FileOpen("ForgeAI_Audit_Tampered.bin", FILE_WRITE | FILE_BIN);
      if(wh != INVALID_HANDLE) { FileWriteArray(wh, raw, 0, (int)ArraySize(raw)); FileClose(wh); }
      AuditCheck("tampered ciphertext is rejected (authenticated)",
                 !model.LoadWeightsSecure("ForgeAI_Audit_Tampered.bin", "s3cr3t-2026", "MODEL1"));

      FileDelete("ForgeAI_Audit_Secure.bin");
      FileDelete("ForgeAI_Audit_Tampered.bin");
   }

   //----------------------------------------------- E4 inference engine
   AuditSection("E4 InferenceEngine (frozen hot path)");
   {
      CSequential model;
      CDenseLayer h(8, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt(0.05);
      CBinaryCrossEntropy loss;
      BuildSmallModel(model, h, o, opt, loss, X, Y);

      CInferenceEngine eng;
      AuditCheck("Freeze() on a built model", eng.Freeze(&model));
      AuditCheck("engine reports the right shapes", eng.InputSize() == 2 && eng.OutputSize() == 1);

      vector q;
      q.Init(2); q[0] = 0.73; q[1] = 0.21;
      AuditNear("PredictFast matches Predict", eng.PredictFast(q), model.Predict(q), 1e-15);

      vector wrong;
      wrong.Init(5);
      AuditNear("PredictFast rejects a wrong shape", eng.PredictFast(wrong), 0.0, 0.0);
      vector outv;
      AuditCheck("PredictFastVector rejects a wrong shape", !eng.PredictFastVector(wrong, outv));
      AuditCheck("PredictFastVector works for the right shape", eng.PredictFastVector(q, outv) && outv.Size() == 1);

      CInferenceEngine eng2;
      CSequential unbuilt;
      CDenseLayer o3(1, AF_SIGMOID);
      unbuilt.Add(&o3);
      unbuilt.Compile(&opt, &loss, NULL);
      AuditCheck("Freeze() refuses an unbuilt model", !eng2.Freeze(&unbuilt));
   }

   //----------------------------------------------- E5 replay buffer
   AuditSection("E5 ReplayBuffer (circular, balanced, anchored, persistent)");
   {
      CReplayBuffer buf(20);
      vector f;
      f.Init(3);
      // 4 wins-long, 4 wins-short, 2 losses-long, 2 losses-short
      for(int i = 0; i < 4; i++) { f[0] = i; f[1] = i + 1; f[2] = i + 2; buf.Add((ulong)(100 + i), +1, 10.0, 1.0, f); }
      for(int i = 0; i < 4; i++) { f[0] = i; f[1] = i + 1; f[2] = i + 2; buf.Add((ulong)(200 + i), -1, 10.0, 0.0, f); }
      for(int i = 0; i < 2; i++) { f[0] = i; f[1] = i + 1; f[2] = i + 2; buf.Add((ulong)(300 + i), +1, -5.0, 0.0, f); }
      for(int i = 0; i < 2; i++) { f[0] = i; f[1] = i + 1; f[2] = i + 2; buf.Add((ulong)(400 + i), -1, -5.0, 1.0, f); }
      AuditCheck("buffer holds 12 experiences", buf.Size() == 12, IntegerToString(buf.Size()));

      matrix Xb, yb;
      AuditCheck("GetMatrices builds 12x3", buf.GetMatrices(Xb, yb) && Xb.Rows() == 12 && Xb.Cols() == 3);
      bool okBal = buf.GetBalancedMatrices(Xb, yb);
      int balRows = (int)Xb.Rows();
      AuditCheck("GetBalancedMatrices balances to 2 per stratum (8 rows)", okBal && balRows == 8,
                 IntegerToString(balRows));

      vector anch;
      anch.Init(3);
      anch[0] = 0.5; anch[1] = 0.5; anch[2] = 0.5;
      for(int i = 0; i < 10; i++) buf.AddAnchorExperience(anch, (i % 2 == 0) ? 1.0 : 0.0, 1);
      AuditCheck("10 anchors stored", buf.AnchorSize() == 10);
      matrix Xm, ym;
      bool okMix = buf.GetMixedMatrices(Xm, ym, 0.30);
      int mixRows = (int)Xm.Rows();
      AuditCheck("GetMixedMatrices mixes online + anchors (8+3)", okMix && mixRows == 11,
                 IntegerToString(mixRows));

      // Persistencia
      AuditCheck("SaveToFile", buf.SaveToFile("ForgeAI_Audit_Buffer.bin"));
      CReplayBuffer buf2(20);
      AuditCheck("LoadFromFile", buf2.LoadFromFile("ForgeAI_Audit_Buffer.bin"));
      AuditNear("buffer size restored", buf2.Size(), 12, 0);
      SFeedbackExperience e1, e2;
      buf.GetExperience(3, e1);
      buf2.GetExperience(3, e2);
      AuditCheck("experience restored (ticket + label + features)",
                 e1.ticket == e2.ticket && MathAbs(e1.label - e2.label) < 1e-15 &&
                 e1.features.Size() == e2.features.Size());
      FileDelete("ForgeAI_Audit_Buffer.bin");

      // Envolvente circular + descarte por dimension
      CReplayBuffer small(10);
      for(int i = 0; i < 25; i++) {
         vector v;
         v.Init(2); v[0] = i; v[1] = -i;
         small.Add((ulong)i, 1, 1.0, 1.0, v);
      }
      AuditCheck("capacity is enforced (10)", small.Size() == 10);
      SFeedbackExperience oldest;
      small.GetExperience(0, oldest);
      AuditNear("oldest surviving ticket is 15", (double)oldest.ticket, 15.0, 0.0);

      vector bad;
      bad.Init(5);
      small.Add((ulong)999, 1, 1.0, 1.0, bad);
      matrix Xs, ys;
      AuditCheck("rows with the wrong feature size are excluded",
                 small.GetMatrices(Xs, ys) && Xs.Cols() == 2, IntegerToString((int)Xs.Cols()));
   }

   //----------------------------------------------- E6 normalisers
   AuditSection("E6 Normalisers");
   {
      double d[5] = { 2.0, 4.0, 6.0, 8.0, 10.0 };
      CMinMaxNormalizer mm;
      AuditCheck("min-max Fit", mm.Fit(d, 5));
      AuditNear("min-max maps min to 0", mm.Transform(2.0), 0.0, 1e-12);
      AuditNear("min-max maps max to 1", mm.Transform(10.0), 1.0, 1e-12);
      AuditNear("min-max inverse round trip", mm.InvTransform(mm.Transform(6.0)), 6.0, 1e-12);

      double cst[4] = { 3, 3, 3, 3 };
      CMinMaxNormalizer m2;
      AuditCheck("constant series is fitted without division by zero", m2.Fit(cst, 4));
      AuditFinite("constant series transform", m2.Transform(3.0));

      CZScoreNormalizer zs;
      AuditCheck("z-score Fit", zs.Fit(d, 5));
      AuditNear("z-score mean is recovered", zs.Mean(), 6.0, 1e-12);
      double sum = 0.0;
      for(int i = 0; i < 5; i++) sum += zs.Transform(d[i]);
      AuditNear("z-score of the sample sums to ~0", sum, 0.0, 1e-9);
      AuditNear("z-score inverse round trip", zs.InvTransform(zs.Transform(4.0)), 4.0, 1e-12);

      CMinMaxNormalizer bad;
      double empty[];
      AuditCheck("Fit on empty data returns false", !bad.Fit(empty, 0));

      // Out-of-sample scaler
      matrix Xtr;
      Xtr.Init(4, 2);
      Xtr[0][0] = 1; Xtr[0][1] = 10;
      Xtr[1][0] = 2; Xtr[1][1] = 20;
      Xtr[2][0] = 3; Xtr[2][1] = 30;
      Xtr[3][0] = 4; Xtr[3][1] = 40;
      COutOfSampleScaler oos;
      AuditCheck("OOS scaler Fit", oos.Fit(Xtr));
      AuditCheck("OOS scaler Transform", oos.Transform(Xtr));
      double m0 = 0, m1 = 0, s0 = 0;
      for(int i = 0; i < 4; i++) { m0 += Xtr[i][0]; m1 += Xtr[i][1]; }
      m0 /= 4; m1 /= 4;
      for(int i = 0; i < 4; i++) s0 += (Xtr[i][0]) * (Xtr[i][0]);
      AuditNear("OOS scaling centres feature 0", m0, 0.0, 1e-9);
      AuditNear("OOS scaling centres feature 1", m1, 0.0, 1e-9);
      // ddof=(n-1) muestral por diseno -> varianza (n-1)/n = 0.75 con n=4
      AuditNear("OOS scaling variance equals (n-1)/n by design", s0 / 4.0, 0.75, 1e-9);
      // (linea auxiliar eliminada)
   }

   //----------------------------------------------- E7 purged CV
   AuditSection("E7 Purged & embargoed K-fold");
   {
      CPurgedKFold cv(5, 3, 3);
      SCVFold folds[];
      AuditCheck("Split on 100 samples", cv.Split(100, folds) && ArraySize(folds) == 5);

      bool disjoint = true, covered = true;
      int coverage[];
      ArrayResize(coverage, 100);
      ArrayInitialize(coverage, 0);
      for(int k = 0; k < ArraySize(folds); k++) {
         for(int i = 0; i < folds[k].testCount; i++) coverage[folds[k].testIndices[i]]++;
         for(int i = 0; i < folds[k].trainCount; i++) {
            int ti = folds[k].trainIndices[i];
            for(int j = 0; j < folds[k].testCount; j++)
               if(ti == folds[k].testIndices[j]) disjoint = false;
         }
      }
      for(int i = 0; i < 100; i++) if(coverage[i] != 1) covered = false;
      AuditCheck("train and test folds never overlap", disjoint);
      AuditCheck("every sample is tested exactly once", covered);

      // Purga: ningun indice de train a menos de purgeWindow del test
      bool purged = true;
      for(int k = 0; k < ArraySize(folds); k++) {
         int testStart = folds[k].testIndices[0];
         for(int i = 0; i < folds[k].trainCount; i++) {
            int ti = folds[k].trainIndices[i];
            if(ti >= testStart - 3 && ti <= testStart + folds[k].testCount + 5) purged = false;
         }
      }
      AuditCheck("purge + embargo windows are respected", purged);

      AuditCheck("Split rejects too few samples", !cv.Split(4, folds));

      // Uniqueness weighting
      STimeInterval iv[];
      ArrayResize(iv, 3);
      iv[0].startTime = D'2026.01.01'; iv[0].endTime = D'2026.01.02';
      iv[1].startTime = D'2026.01.01'; iv[1].endTime = D'2026.01.02';
      iv[2].startTime = D'2026.01.05'; iv[2].endTime = D'2026.01.06';
      vector w;
      AuditCheck("uniqueness weights computed", CPurgedKFold::CalculateSampleUniqueness(iv, w));
      AuditCheck("overlapping samples are down-weighted", w[0] < w[2],
                DoubleToString(w[0], 4) + " vs " + DoubleToString(w[2], 4));
      AuditNear("weights are normalised to N", w[0] + w[1] + w[2], 3.0, 1e-9);
   }

   //----------------------------------------------- E8 feature importance
   AuditSection("E8 Permutation feature importance");
   {
      matrix Xi, Yi;
      const int N = 180;
      Xi.Init(N, 3);
      Yi.Init(N, 1);
      for(int i = 0; i < N; i++) {
         double sig = (i % 2 == 0) ? 1.0 : -1.0;
         double noise1 = MathSin(i * 3.7) * 0.5;
         double noise2 = MathCos(i * 1.13) * 0.5;
         Xi[i][0] = sig * 2.0;      // informative
         Xi[i][1] = noise1;         // noise
         Xi[i][2] = noise2;         // noise
         Yi[i][0] = (sig > 0) ? 1.0 : 0.0;
      }
      CSequential model;
      CDenseLayer h(8, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt(0.02);
      CBinaryCrossEntropy loss;
      model.Add(&h); model.Add(&o);
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(3);
      model.Fit(Xi, Yi, 32, 250, 0.0);

      vector imp;
      bool ok = model.ComputeFeatureImportance(Xi, Yi, imp, 3);
      AuditCheck("ComputeFeatureImportance returns true", ok);
      AuditCheck("one score per feature", imp.Size() == 3, IntegerToString((int)imp.Size()));
      AuditCheck("the informative feature ranks first", imp[0] > imp[1] && imp[0] > imp[2],
                DoubleToString(imp[0], 6) + " / " + DoubleToString(imp[1], 6) + " / " + DoubleToString(imp[2], 6));

      vector pct;
      AuditCheck("CFeatureImportanceEvaluator wraps it", CFeatureImportanceEvaluator::Evaluate(&model, Xi, Yi, pct, 3));
      AuditNear("percentages sum to 100", pct[0] + pct[1] + pct[2], 100.0, 1e-6);
   }

   //----------------------------------------------- E9 data utils
   AuditSection("E9 Data utilities");
   {
      double series[10];
      for(int i = 0; i < 10; i++) series[i] = i;
      double Xw[], yw[];
      int samples = 0;
      CreateWindows(series, 3, Xw, yw, samples);
      AuditCheck("CreateWindows sample count", samples == 7, IntegerToString(samples));
      AuditNear("CreateWindows first window", Xw[0], 0.0, 0.0);
      AuditNear("CreateWindows first label", yw[0], 3.0, 0.0);
      AuditNear("CreateWindows last label", yw[samples - 1], 9.0, 0.0);
      CreateWindows(series, 20, Xw, yw, samples);
      AuditCheck("CreateWindows handles a short series", samples == 0);

      AuditNear("TrainValSplit 80/20", (double)TrainValSplit(100, 0.2), 80.0, 0.0);
      AuditNear("TrainValSplit clamps negative", (double)TrainValSplit(100, -1.0), 100.0, 0.0);
      AuditNear("TrainValSplit clamps > 0.9", (double)TrainValSplit(100, 0.99), 10.0, 0.0);

      int idx[];
      ShuffleIndices(idx, 50);
      AuditCheck("ShuffleIndices produces a permutation", ArraySize(idx) == 50);

      datetime ts[4];
      ts[0] = D'2026.01.01'; ts[1] = D'2026.01.02'; ts[2] = D'2026.01.03'; ts[3] = D'2026.01.04';
      AuditCheck("monotonic timestamps accepted", CDataPipelineUtils::AssertNoLookAheadTime(ts));
      datetime bad[3];
      bad[0] = D'2026.01.03'; bad[1] = D'2026.01.02'; bad[2] = D'2026.01.04';
      AuditCheck("non-monotonic timestamps detected", !CDataPipelineUtils::AssertNoLookAheadTime(bad));

      AuditCheck("filename builder includes symbol and period",
                StringFind(ForgeAI_GetBinaryFilename("M", "EURUSD", PERIOD_H1, 123), "EURUSD_PERIOD_H1_123") > 0,
                ForgeAI_GetBinaryFilename("M", "EURUSD", PERIOD_H1, 123));
   }

   //----------------------------------------------- E10 multiclass (fixed path)
   AuditSection("E10 Multi-class with the new CSoftmaxLayer + CategoricalCrossEntropy");
   {
      const int per = 60;
      matrix Xc, Yc;
      Xc.Init(per * 3, 2);
      Yc.Init(per * 3, 3);
      double cx[3] = { 0.0, 3.0, 1.5 };
      double cy[3] = { 0.0, 0.0, 3.0 };
      int row = 0;
      for(int c = 0; c < 3; c++)
         for(int i = 0; i < per; i++) {
            double ang = 2.0 * M_PI * (double)(i % 20) / 20.0;
            double rad = 0.15 + 0.45 * (double)(i / 20) / 3.0;
            Xc[row][0] = cx[c] + rad * MathCos(ang);
            Xc[row][1] = cy[c] + rad * MathSin(ang);
            for(int k = 0; k < 3; k++) Yc[row][k] = (k == c) ? 1.0 : 0.0;
            row++;
         }

      CSequential model;
      CDenseLayer h(24, AF_TANH, INIT_HE_UNIFORM, "h");
      CDenseLayer o(3, AF_LINEAR, INIT_GLOROT_UNIFORM, "o");
      CSoftmaxLayer sm("sm");
      model.Add(&h); model.Add(&o); model.Add(&sm);
      CAdam opt(0.01);
      CCategoricalCrossEntropy cce;
      CCategoricalAccuracy acc;
      model.Compile(&opt, &cce, &acc);
      model.SetVerbose(false);
      model.Build(2);
      model.Fit(Xc, Yc, 24, 400, 0.0);

      double a = model.EvaluateMetric(Xc, Yc);
      AuditCheck("3-class softmax+CCE accuracy > 0.95", a > 0.95, "acc=" + DoubleToString(a, 6));
      AuditCheck("CCE loss < 0.1", model.EvaluateLoss(Xc, Yc) < 0.1,
                "loss=" + DoubleToString(model.EvaluateLoss(Xc, Yc), 8));

      vector p;
      model.Predict(Xc.Row(0), p);
      AuditNear("softmax output sums to 1", p[0] + p[1] + p[2], 1.0, 1e-12);

      // Gradiente de la capa softmax: comprobacion numerica del Jacobiano
      vector zg, gg;
      zg.Init(3);
      zg[0] = 0.4; zg[1] = -0.3; zg[2] = 0.9;
      gg.Init(3);
      gg[0] = 0.5; gg[1] = -0.2; gg[2] = 0.1;
      vector ysm, gs;
      sm.Forward(zg, ysm, true);
      sm.Backward(zg, gg, gs);
      double worst = 0;
      for(int i = 0; i < 3; i++) {
         double eps = 1e-6;
         vector zp = zg, zm = zg, yp, ym;
         zp[i] += eps; zm[i] -= eps;
         sm.Forward(zp, yp, false);
         sm.Forward(zm, ym, false);
         sm.Forward(zg, ysm, true);
         double dotP = 0, dotM = 0;
         for(int k = 0; k < 3; k++) { dotP += gg[k] * yp[k]; dotM += gg[k] * ym[k]; }
         worst = MathMax(worst, MathAbs(gs[i] - (dotP - dotM) / (2.0 * eps)));
      }
      AuditCheck("softmax Jacobian matches finite differences", worst < 1e-7,
                "maxErr=" + DoubleToString(worst, 12));
   }

   //----------------------------------------------- E11 temporal split
   AuditSection("E11 Chronological train/validation split");
   {
      const int N = 100;
      matrix Xt, Yt;
      Xt.Init(N, 1);
      Yt.Init(N, 1);
      for(int i = 0; i < N; i++) { Xt[i][0] = (double)i / (double)N; Yt[i][0] = (i < N / 2) ? 1.0 : 0.0; }

      CSequential model;
      CDenseLayer lin(1, AF_LINEAR, INIT_ZEROS, "lin");
      model.Add(&lin);
      CAdam opt(0.01);
      CMSE loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(1);
      model.SetTemporalSplit(true);
      AuditCheck("TemporalSplit flag is reported", model.TemporalSplit());

      CValCapture cap;
      model.AddCallback(&cap);
      model.Fit(Xt, Yt, 16, 1, 0.2);
      AuditCheck("callbacks fired", cap.epochs == 1);

      // Con particion cronologica la validacion son las ULTIMAS 20 muestras
      matrix Xv, Yv;
      Xv.Init(20, 1);
      Yv.Init(20, 1);
      for(int i = 0; i < 20; i++) { Xv[i][0] = Xt[80 + i][0]; Yv[i][0] = Yt[80 + i][0]; }
      double manual = model.EvaluateLoss(Xv, Yv);
      AuditNear("validation loss equals the loss on the last 20 samples", cap.lastVal, manual, 1e-12);
   }

   //----------------------------------------------- E12 NaN guard
   AuditSection("E12 Non-finite input containment (regression test)");
   {
      CSequential model;
      CDenseLayer h(8, AF_TANH, INIT_GLOROT_UNIFORM, "h");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      CAdam opt(0.05);
      CBinaryCrossEntropy loss;
      BuildSmallModel(model, h, o, opt, loss, X, Y);

      vector bad;
      bad.Init(2);
      bad[0] = AuditNaN();
      bad[1] = AuditInf();
      vector p;
      model.Predict(bad, p);
      bool finite = (p.Size() == 1) && MathIsValidNumber(p[0]);
      AuditCheck("Predict with NaN/Inf input returns a finite value", finite,
                (p.Size() > 0) ? DoubleToString(p[0], 8) : "empty");
   }

   //----------------------------------------------- E13 performance
   AuditSection("E13 Performance benchmark (20-64-32-1, x64 build)");
   {
      CSequential model;
      CDenseLayer h1(64, AF_TANH, INIT_HE_UNIFORM, "h1");
      CDenseLayer h2(32, AF_TANH, INIT_HE_UNIFORM, "h2");
      CDenseLayer o(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "o");
      model.Add(&h1); model.Add(&h2); model.Add(&o);
      CAdam opt(0.001);
      CMSE loss;
      model.Compile(&opt, &loss, NULL);
      model.SetVerbose(false);
      model.Build(20);

      vector in;
      in.Init(20);
      for(int i = 0; i < 20; i++) in[i] = MathSin(i * 0.3) * 0.5;
      vector outv;

      // calentamiento
      for(int i = 0; i < 500; i++) model.Predict(in, outv);

      int reps = 20000;
      ulong t0 = GetMicrosecondCount();
      for(int i = 0; i < reps; i++) model.Predict(in, outv);
      ulong t1 = GetMicrosecondCount();
      double usPerPredict = (double)(t1 - t0) / (double)reps;
      AuditInfo("forward latency: " + DoubleToString(usPerPredict, 3) + " us/call (" +
                DoubleToString(1000000.0 / MathMax(usPerPredict, 0.001), 0) + " calls/s)");
      AuditCheck("forward pass under 200 us (usable in OnTick)", usPerPredict < 200.0);

      CInferenceEngine eng;
      eng.Freeze(&model);
      t0 = GetMicrosecondCount();
      double acc = 0;
      for(int i = 0; i < reps; i++) acc += eng.PredictFast(in);
      t1 = GetMicrosecondCount();
      double usFast = (double)(t1 - t0) / (double)reps;
      AuditInfo("InferenceEngine.PredictFast: " + DoubleToString(usFast, 3) + " us/call");
      AuditFinite("benchmark output finite", acc);

      // Throughput de entrenamiento
      const int NT = 2000;
      matrix XT, YT;
      XT.Init(NT, 20);
      YT.Init(NT, 1);
      for(int i = 0; i < NT; i++) {
         double s = 0;
         for(int j = 0; j < 20; j++) { XT[i][j] = MathSin(i * 0.01 + j * 0.37); s += XT[i][j]; }
         YT[i][0] = (s > 0) ? 1.0 : 0.0;
      }
      t0 = GetMicrosecondCount();
      model.Fit(XT, YT, 32, 3, 0.0);
      t1 = GetMicrosecondCount();
      double ms = (double)(t1 - t0) / 1000.0;
      double samplesPerSec = (double)(NT * 3) / (ms / 1000.0);
      AuditInfo("training: " + DoubleToString(ms, 1) + " ms for 3 epochs x 2000 samples (" +
                DoubleToString(samplesPerSec, 0) + " samples/s)");
      AuditCheck("training throughput > 2000 samples/s", samplesPerSec > 2000.0);
      AuditFinite("training did not blow up", model.EvaluateLoss(XT, YT));
   }

   AuditEnd();
}
//+------------------------------------------------------------------+
