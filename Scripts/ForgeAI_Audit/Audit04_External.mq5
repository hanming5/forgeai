//+------------------------------------------------------------------+
//|  Audit04_External.mq5 — Block F: cross-validation against         |
//|  INDEPENDENT numeric references built outside ForgeAI.            |
//|                                                                   |
//|  F1  OLS by normal equations (what sklearn LinearRegression does)  |
//|  F2  Binary logistic regression by IRLS / Newton-Raphson           |
//|  F3  Multinomial logistic regression by full Newton on softmax     |
//|  F4  Hand-coded backprop reference vs ForgeAI MLP, step by step    |
//|                                                                   |
//|  These references use matrix inversion / Newton steps instead of   |
//|  gradient descent, so agreement is evidence of numeric correctness |
//|  rather than of self-consistency.                                  |
//+------------------------------------------------------------------+
#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

#define F_DIM   12     // max unknowns in one linear system
#define F_ROWS  500    // max samples

//--- linear system solved in place (Gauss-Jordan, partial pivoting)
double gA[F_DIM][F_DIM];
double gB[F_DIM];

bool GaussSolve(const int n) {
   for(int col = 0; col < n; col++) {
      int piv = col;
      for(int r = col + 1; r < n; r++)
         if(MathAbs(gA[r][col]) > MathAbs(gA[piv][col])) piv = r;
      if(MathAbs(gA[piv][col]) < 1e-14) return false;
      if(piv != col) {
         for(int c = 0; c < n; c++) {
            double t = gA[col][c]; gA[col][c] = gA[piv][c]; gA[piv][c] = t;
         }
         double tb = gB[col]; gB[col] = gB[piv]; gB[piv] = tb;
      }
      double d = gA[col][col];
      for(int c = col; c < n; c++) gA[col][c] /= d;
      gB[col] /= d;
      for(int r = 0; r < n; r++) {
         if(r == col) continue;
         double f = gA[r][col];
         if(f == 0.0) continue;
         for(int c = col; c < n; c++) gA[r][c] -= f * gA[col][c];
         gB[r] -= f * gB[col];
      }
   }
   return true;
}

double Uni01()  { return ((double)MathRand() + 0.5) / 32768.0; }
double UniSym() { return 2.0 * Uni01() - 1.0; }

double Sigmoid(const double z) { return 1.0 / (1.0 + MathExp(-z)); }

void SoftmaxVec(const double &z[], double &p[], const int k) {
   double mx = z[0];
   for(int i = 1; i < k; i++) if(z[i] > mx) mx = z[i];
   double s = 0.0;
   for(int i = 0; i < k; i++) { p[i] = MathExp(z[i] - mx); s += p[i]; }
   for(int i = 0; i < k; i++) p[i] /= s;
}

//------------------------------------------------------------------
void OnStart() {
   AuditBegin("AUDIT-04 external references (OLS / IRLS / Newton / manual backprop)");

   //===========================================================
   // F1  Ordinary least squares: normal equations vs ForgeAI
   //===========================================================
   AuditSection("F1 OLS: normal equations vs trained linear model");
   {
      ForgeAI_SetSeed(915001);
      const int n = 400, d = 3;
      matrix X(n, d), Y(n, 1);
      for(int i = 0; i < n; i++) {
         for(int j = 0; j < d; j++) X[i][j] = UniSym();
         double noise = 0.02 * UniSym();
         Y[i][0] = 0.4 + 1.5 * X[i][0] - 2.0 * X[i][1] + 0.75 * X[i][2] + noise;
      }

      // reference: theta = (XtX)^-1 Xty with an intercept column
      for(int a = 0; a < d + 1; a++) {
         gB[a] = 0.0;
         for(int b = 0; b < d + 1; b++) gA[a][b] = 0.0;
      }
      for(int i = 0; i < n; i++) {
         double xv[4];
         xv[0] = 1.0;
         for(int j = 0; j < d; j++) xv[j + 1] = X[i][j];
         for(int a = 0; a < d + 1; a++) {
            gB[a] += xv[a] * Y[i][0];
            for(int b = 0; b < d + 1; b++) gA[a][b] += xv[a] * xv[b];
         }
      }
      bool solved = GaussSolve(d + 1);
      double theta[4];
      for(int a = 0; a < d + 1; a++) theta[a] = gB[a];
      AuditCheck("normal equations solved", solved, "intercept=" + DoubleToString(theta[0], 8));
      AuditNear("OLS intercept reference is 0.4", theta[0], 0.4, 0.02);
      AuditNear("OLS w1 reference is 1.5", theta[1], 1.5, 0.02);
      AuditNear("OLS w2 reference is -2.0", theta[2], -2.0, 0.02);
      AuditNear("OLS w3 reference is 0.75", theta[3], 0.75, 0.02);

      CSequential lin;
      CDenseLayer out(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "out");
      lin.Add(&out);
      CAdam opt(0.05);
      CMSE loss;
      CAccuracy metric;
      lin.Compile(&opt, &loss, &metric);
      lin.SetVerbose(false);
      lin.Build(d);
      lin.Fit(X, Y, n, 4000, 0.0);

      double maxW = 0.0;
      for(int j = 0; j < d; j++)
         maxW = MathMax(maxW, MathAbs(out.m_W[0][j] - theta[j + 1]));
      double dB = MathAbs(out.m_b[0] - theta[0]);
      AuditCheck("ForgeAI weights match OLS coefficients", maxW < 5e-3,
                 "max|dW|=" + DoubleToString(maxW, 15));
      AuditCheck("ForgeAI bias matches OLS intercept", dB < 5e-3,
                 "|db|=" + DoubleToString(dB, 15));

      // functional check: same hyperplane as the reference
      double maxPred = 0.0, ssTot = 0.0, ssRes = 0.0, meanY = 0.0;
      for(int i = 0; i < n; i++) meanY += Y[i][0];
      meanY /= (double)n;
      for(int i = 0; i < n; i++) {
         double ref = theta[0];
         for(int j = 0; j < d; j++) ref += theta[j + 1] * X[i][j];
         vector p;
         lin.Predict(X.Row(i), p);
         double got = (p.Size() > 0) ? p[0] : 0.0;
         maxPred = MathMax(maxPred, MathAbs(got - ref));
         ssRes += (Y[i][0] - got) * (Y[i][0] - got);
         ssTot += (Y[i][0] - meanY) * (Y[i][0] - meanY);
      }
      AuditCheck("predictions agree with the reference hyperplane", maxPred < 1e-2,
                 "max|dp|=" + DoubleToString(maxPred, 10));
      AuditCheck("R2 vs the noisy target > 0.999", 1.0 - ssRes / ssTot > 0.999,
                 "R2=" + DoubleToString(1.0 - ssRes / ssTot, 8));
   }

   //===========================================================
   // F2  Binary logistic regression: IRLS vs sigmoid + BCE
   //===========================================================
   AuditSection("F2 Logistic regression: IRLS (Newton) vs sigmoid+BCE");
   {
      ForgeAI_SetSeed(915002);
      const int n = 300, d = 2;
      matrix X(n, d), Y(n, 1);
      double yv[F_ROWS];
      for(int i = 0; i < n; i++) {
         X[i][0] = 1.5 * UniSym();
         X[i][1] = 1.5 * UniSym();
         double pTrue = Sigmoid(0.3 + 1.1 * X[i][0] - 0.9 * X[i][1]);
         yv[i] = (Uni01() < pTrue) ? 1.0 : 0.0;
         Y[i][0] = yv[i];
      }
      int ones = 0;
      for(int i = 0; i < n; i++) if(yv[i] > 0.5) ones++;

      double theta[3] = { 0.0, 0.0, 0.0 };
      bool okIris = true;
      for(int it = 0; it < 40 && okIris; it++) {
         for(int a = 0; a < 3; a++) {
            gB[a] = 0.0;
            for(int b = 0; b < 3; b++) gA[a][b] = (a == b) ? 1e-9 : 0.0;
         }
         for(int i = 0; i < n; i++) {
            double xv[3] = { 1.0, X[i][0], X[i][1] };
            double z = theta[0] * xv[0] + theta[1] * xv[1] + theta[2] * xv[2];
            double p = Sigmoid(z);
            double w = MathMax(p * (1.0 - p), 1e-10);
            double r = yv[i] - p;
            for(int a = 0; a < 3; a++) {
               gB[a] += xv[a] * r;
               for(int b = 0; b < 3; b++) gA[a][b] += w * xv[a] * xv[b];
            }
         }
         if(!GaussSolve(3)) { okIris = false; break; }
         for(int a = 0; a < 3; a++) theta[a] += gB[a];
      }
      AuditCheck("IRLS converged to the MLE", okIris,
                 "b0=" + DoubleToString(theta[0], 6) +
                 " b1=" + DoubleToString(theta[1], 6) +
                 " b2=" + DoubleToString(theta[2], 6));
      AuditCheck("class balance is usable", ones > 60 && ones < n - 60,
                 "positives=" + IntegerToString(ones));

      CSequential logit;
      CDenseLayer pout(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "p");
      logit.Add(&pout);
      CAdam opt(0.05);
      CBinaryCrossEntropy bce;
      CAccuracy acc;
      logit.Compile(&opt, &bce, &acc);
      logit.SetVerbose(false);
      logit.Build(d);
      logit.Fit(X, Y, n, 3000, 0.0);

      double maxW = MathMax(MathAbs(pout.m_W[0][0] - theta[1]),
                            MathAbs(pout.m_W[0][1] - theta[2]));
      double dB = MathAbs(pout.m_b[0] - theta[0]);
      AuditCheck("ForgeAI coefficients match the IRLS MLE", maxW < 0.05,
                 "max|dW|=" + DoubleToString(maxW, 15));
      AuditCheck("ForgeAI intercept matches the IRLS MLE", dB < 0.05,
                 "|db|=" + DoubleToString(dB, 15));

      double meanP = 0.0;
      for(int i = 0; i < n; i++) {
         vector p;
         logit.Predict(X.Row(i), p);
         double ref = Sigmoid(theta[0] + theta[1] * X[i][0] + theta[2] * X[i][1]);
         meanP += MathAbs(((p.Size() > 0) ? p[0] : 0.0) - ref);
      }
      meanP /= (double)n;
      AuditCheck("mean |p_forge - p_reference| < 0.01", meanP < 0.01,
                 "mean=" + DoubleToString(meanP, 8));
   }

   //===========================================================
   // F3  Multinomial logistic: full Newton vs softmax layer + CCE
   //===========================================================
   AuditSection("F3 Multinomial logistic: Newton on softmax vs ForgeAI softmax+CCE");
   {
      ForgeAI_SetSeed(915003);
      const int n = 300, d = 2, K = 3, P = 3;   // intercept + 2 features
      matrix X(n, d), Y(n, K);
      int label[F_ROWS];
      for(int i = 0; i < n; i++) {
         X[i][0] = 1.6 * UniSym();
         X[i][1] = 1.6 * UniSym();
         double z[3], p[3];
         z[0] = 1.2 * X[i][0] + 0.4 * X[i][1];
         z[1] = -0.8 * X[i][0] + 1.0 * X[i][1];
         z[2] = -0.5 * X[i][0] - 1.2 * X[i][1];
         SoftmaxVec(z, p, K);
         double u = Uni01(), acc2 = 0.0;
         int lab = K - 1;
         for(int c = 0; c < K; c++) {
            acc2 += p[c];
            if(u <= acc2) { lab = c; break; }
         }
         label[i] = lab;
         for(int c = 0; c < K; c++) Y[i][c] = (c == lab) ? 1.0 : 0.0;
      }

      // reference: Newton steps on the multinomial log-likelihood
      double theta[3][3];
      for(int k = 0; k < K; k++)
         for(int a = 0; a < P; a++) theta[k][a] = 0.0;

      bool okNewt = true;
      for(int it = 0; it < 25 && okNewt; it++) {
         for(int a = 0; a < K * P; a++) {
            gB[a] = 0.0;
            for(int b = 0; b < K * P; b++) gA[a][b] = (a == b) ? 1e-8 : 0.0;
         }
         for(int i = 0; i < n; i++) {
            double xv[3] = { 1.0, X[i][0], X[i][1] };
            double z[3], pr[3];
            for(int k = 0; k < K; k++)
               z[k] = theta[k][0] * xv[0] + theta[k][1] * xv[1] + theta[k][2] * xv[2];
            SoftmaxVec(z, pr, K);
            for(int k = 0; k < K; k++) {
               double g = pr[k] - Y[i][k];
               for(int a = 0; a < P; a++) gB[k * P + a] += g * xv[a];
               for(int k2 = 0; k2 < K; k2++) {
                  double h = ((k == k2) ? pr[k] : 0.0) - pr[k] * pr[k2];
                  for(int a = 0; a < P; a++)
                     for(int b = 0; b < P; b++)
                        gA[k * P + a][k2 * P + b] += h * xv[a] * xv[b];
               }
            }
         }
         if(!GaussSolve(K * P)) { okNewt = false; break; }
         for(int a = 0; a < K * P; a++) theta[a / P][a % P] -= gB[a];
      }
      AuditCheck("multinomial Newton converged", okNewt);

      int refCorrect = 0;
      for(int i = 0; i < n; i++) {
         double xv[3] = { 1.0, X[i][0], X[i][1] };
         double z[3], pr[3];
         for(int k = 0; k < K; k++)
            z[k] = theta[k][0] * xv[0] + theta[k][1] * xv[1] + theta[k][2] * xv[2];
         SoftmaxVec(z, pr, K);
         int best = 0;
         for(int k = 1; k < K; k++) if(pr[k] > pr[best]) best = k;
         if(best == label[i]) refCorrect++;
      }
      double refAcc = (double)refCorrect / (double)n;

      CSequential multi;
      CDenseLayer head(K, AF_LINEAR, INIT_GLOROT_UNIFORM, "head");
      CSoftmaxLayer sm;
      multi.Add(&head);
      multi.Add(&sm);
      CAdam opt(0.05);
      CCategoricalCrossEntropy cce;
      CCategoricalAccuracy cacc;
      multi.Compile(&opt, &cce, &cacc);
      multi.SetVerbose(false);
      multi.Build(d);
      multi.Fit(X, Y, n, 3000, 0.0);

      int gotCorrect = 0;
      double meanP = 0.0;
      for(int i = 0; i < n; i++) {
         vector p;
         multi.Predict(X.Row(i), p);
         if(p.Size() != K) { meanP = 1.0; continue; }
         int best = 0;
         for(int k = 1; k < K; k++) if(p[k] > p[best]) best = k;
         if(best == label[i]) gotCorrect++;
         double xv[3] = { 1.0, X[i][0], X[i][1] };
         double z[3], pr[3];
         for(int k = 0; k < K; k++)
            z[k] = theta[k][0] * xv[0] + theta[k][1] * xv[1] + theta[k][2] * xv[2];
         SoftmaxVec(z, pr, K);
         for(int k = 0; k < K; k++) meanP += MathAbs(p[k] - pr[k]);
      }
      meanP /= (double)(n * K);
      double gotAcc = (double)gotCorrect / (double)n;
      AuditInfo("reference accuracy=" + DoubleToString(refAcc, 4) +
                " forge accuracy=" + DoubleToString(gotAcc, 4));
      AuditCheck("accuracy matches the Newton reference", MathAbs(gotAcc - refAcc) <= 0.02,
                 "diff=" + DoubleToString(gotAcc - refAcc, 6));
      AuditCheck("mean |p_forge - p_reference| < 0.02", meanP < 0.02,
                 "mean=" + DoubleToString(meanP, 8));
      AuditCheck("ForgeAI accuracy is high on the generated problem", gotAcc > 0.62,
                 "acc=" + DoubleToString(gotAcc, 4));
   }

   //===========================================================
   // F4  Hand-written backprop vs ForgeAI, identical initialisation
   //===========================================================
   AuditSection("F4 Manual backprop reference vs ForgeAI MLP (2-3-1)");
   {
      ForgeAI_SetSeed(915004);
      const int n = 50, d = 2, H = 3;
      matrix X(n, d), Y(n, 1);
      for(int i = 0; i < n; i++) {
         X[i][0] = UniSym();
         X[i][1] = UniSym();
         Y[i][0] = 0.3 * X[i][0] - 0.7 * X[i][1] + 0.2 + 0.05 * UniSym();
      }

      CSequential net;
      CDenseLayer hid(H, AF_TANH, INIT_GLOROT_UNIFORM, "hid");
      CDenseLayer out(1, AF_LINEAR, INIT_GLOROT_UNIFORM, "out");
      net.Add(&hid);
      net.Add(&out);
      CSGD sgd(0.05, 0.0);
      CMSE mse;
      CAccuracy m2;
      net.Compile(&sgd, &mse, &m2);
      net.SetVerbose(false);
      net.Build(d);

      // snapshot of the framework initialisation, layout W[unit][input]
      double Wh[8][8], bh[8], Wo[8][8], bo[8];
      for(int j = 0; j < H; j++) {
         bh[j] = hid.m_b[j];
         for(int i = 0; i < d; i++) Wh[j][i] = hid.m_W[j][i];
      }
      bo[0] = out.m_b[0];
      for(int j = 0; j < H; j++) Wo[0][j] = out.m_W[0][j];

      // reference: full-batch SGD on the mean squared error
      const int steps = 500;
      for(int s = 0; s < steps; s++) {
         double gWh[8][8], gbh[8], gWo[8][8], gbo[8];
         for(int j = 0; j < H; j++) {
            gbh[j] = 0.0;
            gbo[j] = 0.0;
            for(int i = 0; i < d; i++) gWh[j][i] = 0.0;
         }
         gbo[0] = 0.0;
         for(int j = 0; j < H; j++) gWo[0][j] = 0.0;

         for(int i = 0; i < n; i++) {
            double hz[8], ha[8];
            for(int j = 0; j < H; j++) {
               hz[j] = bh[j];
               for(int m = 0; m < d; m++) hz[j] += Wh[j][m] * X[i][m];
               ha[j] = MathTanh(hz[j]);
            }
            double pred = bo[0];
            for(int j = 0; j < H; j++) pred += Wo[0][j] * ha[j];
            double delta = 2.0 * (pred - Y[i][0]) / (double)n;
            gbo[0] += delta;
            for(int j = 0; j < H; j++) {
               gWo[0][j] += delta * ha[j];
               double dh = delta * Wo[0][j] * (1.0 - ha[j] * ha[j]);
               gbh[j] += dh;
               for(int m = 0; m < d; m++) gWh[j][m] += dh * X[i][m];
            }
         }
         for(int j = 0; j < H; j++) {
            bh[j] -= 0.05 * gbh[j];
            for(int m = 0; m < d; m++) Wh[j][m] -= 0.05 * gWh[j][m];
         }
         bo[0] -= 0.05 * gbo[0];
         for(int j = 0; j < H; j++) Wo[0][j] -= 0.05 * gWo[0][j];
      }

      net.Fit(X, Y, n, steps, 0.0);

      double maxDiff = 0.0;
      for(int j = 0; j < H; j++) {
         maxDiff = MathMax(maxDiff, MathAbs(hid.m_b[j] - bh[j]));
         for(int i = 0; i < d; i++) maxDiff = MathMax(maxDiff, MathAbs(hid.m_W[j][i] - Wh[j][i]));
      }
      maxDiff = MathMax(maxDiff, MathAbs(out.m_b[0] - bo[0]));
      for(int j = 0; j < H; j++) maxDiff = MathMax(maxDiff, MathAbs(out.m_W[0][j] - Wo[0][j]));
      AuditCheck("weights match the manual backprop step by step", maxDiff < 1e-9,
                 "max|dW|=" + DoubleToString(maxDiff, 15));

      double refLoss = 0.0;
      for(int i = 0; i < n; i++) {
         double hz[8], ha[8];
         for(int j = 0; j < H; j++) {
            hz[j] = bh[j];
            for(int m = 0; m < d; m++) hz[j] += Wh[j][m] * X[i][m];
            ha[j] = MathTanh(hz[j]);
         }
         double pred = bo[0];
         for(int j = 0; j < H; j++) pred += Wo[0][j] * ha[j];
         refLoss += (pred - Y[i][0]) * (pred - Y[i][0]);
      }
      refLoss /= (double)n;
      double gotLoss = net.EvaluateLoss(X, Y);
      AuditCheck("loss matches the manual reference",
                 MathAbs(gotLoss - refLoss) < 1e-9,
                 "forge=" + DoubleToString(gotLoss, 12) +
                 " ref=" + DoubleToString(refLoss, 12));
      AuditCheck("training actually improved the model", gotLoss < 0.01,
                 "loss=" + DoubleToString(gotLoss, 8));
   }

   AuditEnd();
}
